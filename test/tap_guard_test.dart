/// The home menu lets one tap through per opening: a double tap on a row
/// (the notifications bell) used to pop the drawer and then the page under
/// it, and push twice in one frame.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/navigation/tap_guard.dart';

void main() {
  test(
    'the first tap passes; every later one on the same guard is dropped',
    () {
      final guard = TapGuard();
      expect(guard.allow(), isTrue);
      expect(guard.allow(), isFalse);
      expect(guard.allow(), isFalse);
      // The next opening of the drawer has a new guard.
      expect(TapGuard().allow(), isTrue);
    },
  );
}
