import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Native code can only reach an annotated class; a Dart test cannot start the
  // background isolate, so the annotation itself is what is checked.
  test('the ride notification service class is a native entry point', () {
    final source = File(
      'lib/services/ongoing_ride_notification_service.dart',
    ).readAsStringSync().replaceAll('\r\n', '\n');
    expect(
      source,
      contains(
        "@pragma('vm:entry-point')\nclass OngoingRideNotificationService",
      ),
    );
  });
}
