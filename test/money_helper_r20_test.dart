// Owner round 20: India whole rupees show no decimals, real paise stay; US
// always shows cents.
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/ui/trip_widgets.dart' show receiptMoney;

void main() {
  test('receiptMoney: INR whole, INR paise, USD', () {
    expect(receiptMoney(598.00, 'INR'), '₹598');
    expect(receiptMoney(216.46, 'INR'), '₹216.46');
    expect(receiptMoney(8.5, 'USD'), r'$8.50');
    expect(receiptMoney(8, 'USD'), r'$8.00');
  });
}
