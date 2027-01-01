/// The notification permission is asked after sign-in, on the first arrival on
/// home, and only once: asking at launch put a system dialog in front of a
/// person who had not yet seen what the app is for.
library;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_service.dart';
import '../../services/push_notification_service.dart';

class NotificationPermissionPrompt {
  NotificationPermissionPrompt._();

  static const askedKey = 'notification_permission_asked';

  /// The platform request; true when the rider allowed notifications. A field
  /// so a test can count calls without Firebase.
  @visibleForTesting
  static Future<bool> Function() requester = _request;

  /// What follows a grant: the token is registered with the server (sign-in
  /// ran before the prompt, so it had no token to send).
  @visibleForTesting
  static Future<void> Function() onGranted = _registerToken;

  /// Every later arrival on home registers the token again: the server keeps
  /// one per account, and a sign-in or sign-out on another phone drops it, so
  /// this phone got no more pushes until the next sign-in. A test counts it.
  @visibleForTesting
  static Future<void> Function() onReturn = _registerToken;

  /// Does the phone let SaaradhiGo show notifications? (Android 13+ asks;
  /// a rider who said no can only turn them back on in Settings.)
  // Swappable in tests.
  static Future<bool> Function() osAllows = _osAllows;

  /// Opens SaaradhiGo's page in the phone's Settings.
  // Swappable in tests.
  static Future<bool> Function() openSettings = Geolocator.openAppSettings;

  static Future<bool> _osAllows() async {
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    return settings.authorizationStatus != AuthorizationStatus.denied;
  }

  static Future<bool> _request() async {
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  static Future<void> _registerToken() async {
    final token = await PushNotificationService.getToken();
    if (token != null && token.isNotEmpty) {
      await ApiService().registerPushToken(token);
    }
  }

  /// Asks if it never has on this device; returns whether it asked now.
  static Future<bool> askOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(askedKey) ?? false) {
      try {
        await onReturn();
      } catch (e) {
        debugPrint('Push token refresh failed: $e');
      }
      return false;
    }
    // Marked first: a crash or a second home mount must not ask twice.
    await prefs.setBool(askedKey, true);
    try {
      if (await requester()) await onGranted();
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }
    return true;
  }
}
