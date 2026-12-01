import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/ui/trip_widgets.dart';

/// 1 Dec review: the arrival line read "0 min" (the map's route from the drop).
void main() {
  String f(int n) => '$n min';

  test('the trip record minutes, rounded', () {
    expect(tripMinutesText({'duration_min': '39.00'}, f), '39 min');
    expect(tripMinutesText({'duration_min': '40.6'}, f), '41 min');
  });

  test('never 0 min', () {
    expect(tripMinutesText({'duration_min': '0.00'}, f), isNull);
    expect(tripMinutesText({'duration_min': null}, f), isNull);
    expect(tripMinutesText(<String, dynamic>{}, f), isNull);
    expect(tripMinutesText({'duration_min': '0.4'}, f), '1 min');
  });
}
