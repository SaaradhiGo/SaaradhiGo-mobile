import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/screens/home/rider_flow_screens.dart';

void main() {
  test('the locked fare keeps its cents in dollars, whole rupees in India', () {
    expect(searchingFareText('20.53', 'USD'), r'$20.53');
    expect(searchingFareText(21, 'USD'), r'$21.00');
    expect(searchingFareText('304.00', 'INR'), '₹304');
    expect(searchingFareText(null, 'USD'), isNull);
  });
}
