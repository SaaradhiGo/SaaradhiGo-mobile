import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

class NotificationHelper {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize(String channelId, String channelName) async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@drawable/ic_stat_notify');
    const DarwinInitializationSettings initializationSettingsDarwin =
        // iOS: no prompt here. This runs at app start, before sign-in; the
        // one notifications prompt is NotificationPermissionPrompt.askOnce.
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );
    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
        );

    // Typed v21 call: a `dynamic` positional call failed at runtime and push never started.
    await _notificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse details) {
        // When notification is tapped, we want to ensure the app is in foreground
        // and let the Home screen logic (initState) handle redirection.
        // We can add logic here if we need specific payloads.
        debugPrint('Notification tapped: ${details.payload}');
      },
    );
    // The ongoing-ride foreground service posts on this channel; Android
    // refuses a foreground notification on a channel that does not exist.
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          AndroidNotificationChannel(
            channelId,
            channelName,
            importance: Importance.low,
          ),
        );
  }

  static Future<void> showNotification(
    int id,
    String title,
    String body,
    String channelId,
    String channelName,
  ) async {
    await _notificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          ongoing: true,
          // Round 21: a quiet status line. The push is the one alert per
          // event; updating this never sounds or pops up again.
          importance: Importance.low,
          priority: Priority.low,
          onlyAlertOnce: true,
          silent: true,
          icon: '@drawable/ic_stat_notify',
        ),
      ),
    );
  }
}
