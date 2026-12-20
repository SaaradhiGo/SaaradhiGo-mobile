/// The notification permission is asked after sign-in, on the first arrival on
/// home, and only once: asking at launch put a system dialog in front of a
/// person who had not yet seen what the app is for.
library;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationPermissionPrompt {
  NotificationPermissionPrompt._();

  static const askedKey = 'notification_permission_asked';

  /// The platform request. A field so a test can count calls without Firebase.
  @visibleForTesting
  static Future<void> Function() requester = _request;

  static Future<void> _request() async {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  /// Asks if it never has on this device; returns whether it asked now.
  static Future<bool> askOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(askedKey) ?? false) return false;
    // Marked first: a crash or a second home mount must not ask twice.
    await prefs.setBool(askedKey, true);
    try {
      await requester();
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }
    return true;
  }
}
