import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/core/market/market_dates.dart';
import 'package:saaradhigo_rider/ui/trip_widgets.dart';
import 'package:saaradhigo_rider/utils/money.dart';

void main() {
  // 2026-11-16 16:07 UTC = 21:37 in India, 09:07 in Denver (MST).
  final instant = DateTime.utc(2026, 11, 16, 16, 7);

  test('India stamp is day-first with IST', () {
    const d = MarketDates(isUs: false);
    expect(d.stamp(instant, 'Asia/Kolkata'), '16 Nov 2026, 9:37 PM IST');
    expect(d.clockStamp(instant, 'Asia/Kolkata'), '9:37 PM IST');
  });

  test('US stamp is month-first with the zone abbreviation', () {
    const d = MarketDates(isUs: true);
    expect(d.stamp(instant, 'America/Denver'), 'Nov 16, 2026, 9:07 AM MST');
  });

  test('zone fallback: own zone, INR -> Kolkata, else phone', () {
    expect(
      tripZoneFor(timezone: 'America/Boise', currency: 'INR'),
      'America/Boise',
    );
    expect(tripZoneFor(currency: 'INR'), 'Asia/Kolkata');
    expect(tripZoneFor(currency: 'USD'), isNull);
  });

  test('trip detail line shows the trip clock, not the phone', () {
    expect(
      tripDetailLine(
        'Airport, Shamshabad',
        instant,
        '8 mins',
        zoned: true,
        zone: 'Asia/Kolkata',
        currency: 'INR',
      ),
      'Airport · 9:37 PM IST · 8 min',
    );
  });

  test('India money is whole rupees, half up; USD keeps cents', () {
    expect(formatMoney('776.50', 'INR'), '₹777');
    expect(formatMoney('60.00', 'INR'), '₹60');
    expect(formatMoney(2.0, 'INR'), '₹2');
    expect(formatServerMoney('570.00', 'INR'), '₹570');
    expect(formatMoney('12.5', 'USD'), '\$12.50');
    expect(formatServerMoney('12.50', 'USD'), '\$12.50');
  });
}
