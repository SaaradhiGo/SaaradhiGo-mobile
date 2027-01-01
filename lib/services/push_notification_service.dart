import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../navigation/notification_routes.dart';
import 'waiting_push.dart';
import '../state/ride_notifier.dart';
import 'api_service.dart';

class PushNotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  static Future<void> initialize(ProviderContainer container) async {
    try {
      // Foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Got a message whilst in the foreground!');

        if (message.data['event'] == kChatMessageEvent) {
          announceChatMessage(int.tryParse('${message.data['trip_id']}') ?? 0);
        } else if (message.data['type'] == kWaitingStartedPush) {
          onWaitingStartedPush(
            message.data,
            ride: container.read(rideNotifierProvider),
          );
        } else if (message.data.isNotEmpty) {
          container
              .read(rideNotifierProvider.notifier)
              .updateFromNotification(message.data);
        }

        if (message.notification != null) {
          debugPrint(
            'Message also contained a notification: ${message.notification?.title}',
          );
        }
      });

      // When app is opened from a notification
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('A new onMessageOpenedApp event was published!');
        _openTapped(container, message.data);
      });

      // When app is launched from terminated state via a notification
      // Bounded: main() awaits this before the first frame; on older plugins under
      // UIScene it never completed and the app sat on the splash (iOS round 1).
      RemoteMessage? initialMessage = await _messaging
          .getInitialMessage()
          .timeout(const Duration(seconds: 3), onTimeout: () => null);
      if (initialMessage != null && initialMessage.data.isNotEmpty) {
        // The app is still starting: open once its first screen is up.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _openTapped(container, initialMessage.data),
        );
      }

      // Register the rotation with the server.
      //
      // This used to only debugPrint the new value. FCM replaces a token on
      // reinstall, on device restore and after a long idle period, so the
      // server kept a dead token until the rider next logged in -- and every
      // push in between went nowhere, silently. The token is never printed:
      // anyone holding one can push to that device.
      _messaging.onTokenRefresh.listen((newToken) {
        if (newToken.isEmpty) return;
        debugPrint('FCM token rotated; registering with the server');
        ApiService().registerPushToken(newToken);
      });
    } catch (e) {
      debugPrint('Error initializing PushNotificationService: $e');
    }
  }

  /// A notification was tapped: bring the ride state up to date, then open
  /// the screen it is about.
  static Future<void> _openTapped(
    ProviderContainer container,
    Map<String, dynamic> data,
  ) async {
    if (data.isEmpty) return;
    final ride = container.read(rideNotifierProvider);
    final activeTripId = ride.isActiveRide ? ride.tripId : null;
    openPushedNotification(data, activeTripId: activeTripId);
    // The waiting push moves no ride state; the screen it opens reads the trip.
    if (data['event'] != kChatMessageEvent &&
        data['type'] != kWaitingStartedPush) {
      await container
          .read(rideNotifierProvider.notifier)
          .updateFromNotification(data);
    }
  }

  /// Invalidate this install's token at logout.
  ///
  /// The server clears its own copy inside `POST /auth/logout/`, which is the
  /// half that stops dispatch addressing this handset. This is the device
  /// half: it stops the install holding a credential for a session that has
  /// ended, which matters on a shared or resold phone. Never throws.
  static Future<void> deleteToken() async {
    try {
      await _messaging.deleteToken();
    } catch (e) {
      debugPrint('Error deleting FCM token: $e');
    }
  }

  /// The current token, or null when notifications are not allowed. It only
  /// READS the permission: the one prompt is
  /// `NotificationPermissionPrompt.askOnce` on home, after sign-in.
  static Future<String?> getToken() async {
    try {
      final settings = await _messaging.getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        // iOS: FCM has no token until APNs has handed one to the app, and
        // getToken() throws until then. Wait briefly for it.
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
          for (var i = 0; i < 20; i++) {
            if (await _messaging.getAPNSToken() != null) break;
            await Future<void>.delayed(const Duration(milliseconds: 250));
          }
        }
        String? token = await _messaging.getToken();
        // NOT the token. A push token is a credential: anyone holding it can
        // send this device notifications, and logcat is readable by adb and
        // by crash reporters. The API client already redacts `fcm_token` in
        // request bodies; printing it here put it straight back in the log.
        debugPrint(
          token == null
              ? 'FCM token unavailable'
              : 'FCM token retrieved (${token.length} chars)',
        );
        return token;
      } else {
        debugPrint('Notifications not allowed (yet); no FCM token');
        return null;
      }
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
      return null;
    }
  }
}
