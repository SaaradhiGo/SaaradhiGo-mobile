// Round 21 re-check (Samsung): a driver cancel told the rider nothing about why.
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/core/cancel_notice.dart';
import 'package:saaradhigo_rider/l10n/app_localizations_en.dart';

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
}
