/// The notification permission is asked after sign-in (first arrival on home),
/// once, and never at launch or on the sign-in screen.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/core/notifications/notification_permission.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late int asked;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    asked = 0;
    NotificationPermissionPrompt.requester = () async => asked++;
  });

  test('nothing asks until the home screen calls askOnce', () {
    expect(asked, 0);
  });

  test('askOnce asks the first time and never again', () async {
    expect(await NotificationPermissionPrompt.askOnce(), isTrue);
    expect(await NotificationPermissionPrompt.askOnce(), isFalse);
    expect(asked, 1);
  });

  test('a failing request is swallowed and still counts as asked', () async {
    NotificationPermissionPrompt.requester = () async => throw StateError('x');
    expect(await NotificationPermissionPrompt.askOnce(), isTrue);
    expect(await NotificationPermissionPrompt.askOnce(), isFalse);
  });

  test('launch and sign-in code never request it; home does', () {
    String src(String p) => File(p).readAsStringSync();
    for (final p in [
      'lib/screens/splash/splash_screen.dart',
      'lib/screens/auth/login_screen.dart',
    ]) {
      expect(src(p), isNot(contains('FirebaseMessaging')), reason: p);
      expect(src(p), isNot(contains('requestPermission')), reason: p);
      expect(src(p), isNot(contains('Geolocator')), reason: p);
      expect(
        src(p),
        isNot(contains('NotificationPermissionPrompt')),
        reason: p,
      );
    }
    expect(src('lib/main.dart'), isNot(contains('requestPermission')));
    expect(
      src('lib/screens/home/home_screen.dart'),
      contains('NotificationPermissionPrompt.askOnce'),
    );
  });
}
