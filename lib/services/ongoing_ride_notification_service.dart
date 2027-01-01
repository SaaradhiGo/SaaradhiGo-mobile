import 'dart:async';
import 'dart:ui';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notification_helper.dart';

// The service isolate starts [onStart] from native code, which needs the class
// marked too, or the ride notification stays on "Connecting...".
@pragma('vm:entry-point')
class OngoingRideNotificationService {
  static const String channelId = 'ongoing_ride_channel';
  static const String channelName = 'Ongoing Ride Updates';
  static const int notificationId = 888;

  /// The text to show, kept so the service isolate can put it up when it
  /// starts: a message sent before it listens is lost (round 21).
  static const titleKey = 'ride_notif_title';
  static const contentKey = 'ride_notif_content';

  static Future<void> _keep(String? title, String? content) async {
    final prefs = await SharedPreferences.getInstance();
    if (title == null || content == null) {
      await prefs.remove(titleKey);
      await prefs.remove(contentKey);
      return;
    }
    await prefs.setString(titleKey, title);
    await prefs.setString(contentKey, content);
  }

  /// The kept text, or null when no ride is on.
  @visibleForTesting
  static Future<(String, String)?> keptText() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final title = prefs.getString(titleKey);
    final content = prefs.getString(contentKey);
    return title == null || content == null ? null : (title, content);
  }

  static Future<void> initialize() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;

    await NotificationHelper.initialize(channelId, channelName);

    // Android only: this service exists to keep the ongoing-ride notification
    // in a foreground service. iOS has no foreground services, and configuring
    // it there would only start a second Flutter engine for nothing.
    if (!Platform.isAndroid) return;

    // Initial setup for the background service
    final service = FlutterBackgroundService();

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        // No custom channel: Android restarts this sticky service natively, before Dart
        // can create one ("invalid channel" crash, emulator 16 Nov); the plugin's own is made natively.
        notificationChannelId: null,
        initialNotificationTitle: 'SaaradhiGo Ride',
        initialNotificationContent: 'Connecting...',
        foregroundServiceNotificationId: notificationId,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    return true;
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();

    if (service is AndroidServiceInstance) {
      service.on('setAsForeground').listen((event) {
        service.setAsForegroundService();
      });

      service.on('setAsBackground').listen((event) {
        service.setAsBackgroundService();
      });
    }

    service.on('stopService').listen((event) {
      service.stopSelf();
    });

    // Listen for state updates to refresh the notification
    service.on('update').listen((event) async {
      if (service is AndroidServiceInstance) {
        if (event != null) {
          final title = event['title'] as String?;
          final content = event['content'] as String?;

          if (title != null && content != null) {
            await NotificationHelper.showNotification(
              notificationId,
              title,
              content,
              channelId,
              channelName,
            );
          }
        }
      }
    });

    // Put up the ride's text now; a service with no ride (restarted by
    // Android after the ride ended) goes away instead of "Connecting...".
    final kept = await keptText();
    if (kept == null) {
      await service.stopSelf();
      return;
    }
    if (service is AndroidServiceInstance) {
      await NotificationHelper.showNotification(
        notificationId,
        kept.$1,
        kept.$2,
        channelId,
        channelName,
      );
    }
  }

  static Future<void> startService({
    required String title,
    required String content,
  }) async {
    await _keep(title, content);
    if (kIsWeb || !Platform.isAndroid) return;

    final service = FlutterBackgroundService();
    var isRunning = await service.isRunning();
    if (!isRunning) {
      await service.startService();
    } else {
      service.invoke('update', {'title': title, 'content': content});
    }
  }

  static Future<void> stopService() async {
    await _keep(null, null);
    if (kIsWeb || !Platform.isAndroid) return;

    final service = FlutterBackgroundService();
    service.invoke('stopService');
  }

  static Future<void> updateNotification({
    required String title,
    required String content,
  }) async {
    await _keep(title, content);
    if (kIsWeb || !Platform.isAndroid) return;

    final service = FlutterBackgroundService();
    service.invoke('update', {'title': title, 'content': content});
  }
}
