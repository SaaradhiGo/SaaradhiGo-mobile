import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:saaradhigo_rider/utils/money.dart';
import 'package:saaradhigo_rider/utils/vehicle_text.dart';

/// Play-listing screenshot fixes (18 Dec): one minus style, capitalised colour.
void main() {
  test('negative money is U+2212 before the symbol', () {
    expect(formatMoney(-120, 'INR'), '−₹120');
    expect(formatMoney(-4.5, 'USD'), '−\$4.50');
    expect(formatMoney(120, 'INR'), '₹120');
    expect(formatMoney(-0.2, 'INR'), '₹0');
    expect(formatServerMoney('-4.50', 'USD'), '−\$4.50');
    expect(formatServerMoney('4.50', 'USD'), '\$4.50');
    expect(
      minusStyle(
        NumberFormat.currency(symbol: '₹', decimalDigits: 2).format(-12.5),
      ),
      '−₹12.50',
    );
  });

  test('vehicle colour is capitalised at display', () {
    expect(capitaliseColour('silver'), 'Silver');
    expect(capitaliseColour(' dark GREY '), 'Dark Grey');
    expect(capitaliseColour(null), '');
    expect('${capitaliseColour('silver')} Hyundai Aura', 'Silver Hyundai Aura');
  });
}
