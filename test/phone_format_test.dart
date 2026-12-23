import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/core/phone_format.dart';

void main() {
  test('US number', () {
    expect(formatPhoneForDisplay('+12085550171'), '+1 (208) 555-0171');
  });
  test('India number', () {
    expect(formatPhoneForDisplay('+919704464007'), '+91 97044 64007');
  });
  test('unknown country or bad length falls back to raw', () {
    expect(formatPhoneForDisplay('+447911123456'), '+447911123456');
    expect(formatPhoneForDisplay('+1208555'), '+1208555');
    expect(formatPhoneForDisplay(''), '');
  });
}
