/// What the rider is told when someone else ends their ride (round 21: a
/// driver cancel or a no-show left the rider on Home with no word).
library;

import 'package:flutter/foundation.dart';

import '../l10n/app_localizations.dart';
import '../utils/money.dart';

enum CancelKind {
  driver,
  driverVehicle,
  driverPersonal,
  noShow,
  support,
  unknown,
}

@immutable
class CancelNotice {
  const CancelNotice(this.tripId, this.kind, {this.fee});

  final String tripId;
  final CancelKind kind;

  /// The fee the server says this rider was charged, already formatted.
  final String? fee;
}

/// The notice for a cancel frame or trip record, or null when there is nothing
/// to tell: the rider's own cancel, and a search nobody accepted (the search
/// screen says that itself).
CancelNotice? cancelNoticeFrom(String tripId, Map? data) {
  final by = data?['cancelled_by']?.toString() ?? '';
  if (by == 'rider' || by == 'system') return null;
  final reason = data?['cancellation_reason']?.toString() ?? '';
  final message = data?['message']?.toString().toLowerCase() ?? '';
  final kind = switch (by) {
    'driver' when reason.startsWith('no_show') => CancelKind.noShow,
    // Round 21: the server now sends the driver's reason code (never their note).
    'driver' when reason.startsWith('vehicle_issue') =>
      CancelKind.driverVehicle,
    'driver' when reason.startsWith('personal') => CancelKind.driverPersonal,
    'driver' => CancelKind.driver,
    'admin' => CancelKind.support,
    _ when message.contains('cancelled by support') => CancelKind.support,
    _ => CancelKind.unknown,
  };
  return CancelNotice(
    tripId,
    kind,
    fee: formatServerMoney(
      data?['cancellation_fee'],
      data?['currency']?.toString(),
    ),
  );
}

String cancelNoticeText(AppLocalizations l, CancelNotice n) => switch (n.kind) {
  CancelKind.driver => l.cancelledByDriverNotice,
  CancelKind.driverVehicle => l.cancelledByDriverVehicle,
  CancelKind.driverPersonal => l.cancelledByDriverPersonal,
  CancelKind.noShow =>
    n.fee == null ? l.cancelledNoShowNotice : l.cancelledNoShowFee(n.fee!),
  CancelKind.support => l.opsCancelledNotice,
  CancelKind.unknown => l.msgRideCancelled,
};

/// The one notice on screen, until the rider closes it or books again.
class CancelNoticeState extends ValueNotifier<CancelNotice?> {
  CancelNoticeState._() : super(null);

  static final CancelNoticeState instance = CancelNoticeState._();

  void clear() => value = null;
}
