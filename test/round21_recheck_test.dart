// Round 21 re-check (Samsung): a driver cancel told the rider nothing about why.
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/core/cancel_notice.dart';
import 'package:saaradhigo_rider/l10n/app_localizations_en.dart';
import 'package:saaradhigo_rider/services/trip_charge.dart';

void main() {
  final l = AppLocalizationsEn();

  test('the driver\'s reason code picks the notice', () {
    CancelNotice? n(String reason) => cancelNoticeFrom('7', {
      'cancelled_by': 'driver',
      'cancellation_reason': reason,
    });
    expect(
      cancelNoticeText(l, n('vehicle_issue')!),
      l.cancelledByDriverVehicle,
    );
    expect(cancelNoticeText(l, n('personal')!), l.cancelledByDriverPersonal);
    expect(n('no_show')!.kind, CancelKind.noShow);
  });

  test('no reason (old server, other, safety) keeps the plain notice', () {
    final n = cancelNoticeFrom('7', {'cancelled_by': 'driver'})!;
    expect(cancelNoticeText(l, n), l.cancelledByDriverNotice);
  });

  test('a carried cancellation fee raises what the rider pays (no promo)', () {
    // HYD-270101-V6YQ: the app asked ₹111 while ₹122 was recorded as paid.
    final c = TripCharge.fromTripDetail({
      'rider_payable': '122.00',
      'status': 'completed',
      'final_fare': '111.00',
    });
    expect(c.payable, '122.00');
    expect(c.hasPromo, isFalse);
    expect(c.notCharged, isFalse);
    final r = TripCharge.fromRide({'rider_payable': '122.00'});
    expect(r.payable, '122.00');
  });
}
