import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/screens/home/precise_pickup_screen.dart';

// 24 Dec, Samsung (US): the fare ticket's map strip was about 170 dp tall and
// was fitted with the status bar + 56 on every side, which left no room, so
// the map came out blank and the drop never showed.
void main() {
  test('a short map strip keeps most of its height for the route', () {
    final pad = ticketFitPadding(const Size(400, 170), 32);
    expect(pad.top + pad.bottom, lessThan(170 * 0.5));
    expect(pad.top, greaterThanOrEqualTo(8));
  });

  test('a tall map strip clears the status bar and the back button', () {
    final pad = ticketFitPadding(const Size(411, 600), 24);
    expect(pad.top, 24 + 56);
    expect(pad.left, 40);
  });

  test('a tiny strip still gets a small inset, never a negative space', () {
    final pad = ticketFitPadding(const Size(300, 30), 24);
    expect(pad.top, 8);
    expect(pad.top + pad.bottom, lessThan(30));
  });
}
