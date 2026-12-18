/// A booking the backend refused because the city is paused or not live yet
/// (`CITY_PAUSED` / `CITY_NOT_LIVE`, servers/platform_ops/markets.py).
///
/// Neutral wording, never the generic "failed". The backend's own message does
/// not name the city, so the name comes from the configured live cities
/// (the one containing the pickup) when it can.
library;

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../utils/money.dart' show formatMoney;
import 'market_config_store.dart';

const String kCityPaused = 'CITY_PAUSED';
const String kCityNotLive = 'CITY_NOT_LIVE';

bool isBookingRefusalCode(String? code) =>
    code == kCityPaused || code == kCityNotLive;

/// A cash booking, or a switch to cash, the backend refused for this account
/// (`CASH_NOT_AVAILABLE`, servers/rider/models.py). On the booking socket it
/// arrives as an `error` frame; on `POST /payments/switch/` as `error.code`.
const String kCashNotAvailable = 'CASH_NOT_AVAILABLE';

/// The one sentence a rider sees. It never says why: no review, no fraud, no
/// account status. (The API's own wording is not used, so a wording change
/// there cannot leak a reason into the app.)
const String kCashNotAvailableMessage =
    "Cash isn't available for this ride. Please choose another payment method.";

/// The booking-socket variant. Booking has no payment choice yet (every ride is
/// booked as cash and paid online after the trip if the rider wants), so there
/// is no "other method" to point to: say only what the rider can do.
const String kCashNotAvailableAtBookingMessage =
    "Cash isn't available for this ride right now. Please contact support if "
    'you need help.';

/// The rider's last trip is unpaid (`UNPAID_LAST_TRIP`, booking socket error
/// frame). The server's own message is shown; with `can_retry_card` the card
/// also offers "Pay now" (`POST /payments/unpaid/pay/`).
const String kUnpaidLastTrip = 'UNPAID_LAST_TRIP';

const String kUnpaidFallbackMessage = 'Pay for your last trip to book again.';

/// The sentence for an UNPAID_LAST_TRIP [frame]: the server's message, or a
/// plain fallback when it sent none.
String unpaidLastTripMessage(Map<String, dynamic> frame) {
  final m = frame['message']?.toString().trim();
  return (m == null || m.isEmpty) ? kUnpaidFallbackMessage : m;
}

bool isUnpaidLastTripFrame(Map<String, dynamic> frame) =>
    frame['type'] == 'error' && frame['code']?.toString() == kUnpaidLastTrip;

/// The refusal for an UNPAID_LAST_TRIP [details] (the socket frame, or the
/// card hold's `error.unpaid`): the trip to pay now and its amount (17 Dec).
/// India pays it by checkout (UPI/card); a US card trip by the saved card.
BookingRefusal unpaidRefusal(Map details, {String? message}) {
  final m = message ?? details['message']?.toString().trim();
  final byCard =
      details['pay_by']?.toString() == 'card' ||
      (details['pay_by'] == null && details['can_retry_card'] == true);
  final first = UnpaidDue(
    int.tryParse('${details['trip_id']}'),
    details['amount']?.toString(),
    details['currency']?.toString(),
  );
  final rows = details['trips'];
  final dues = <UnpaidDue>[
    if (rows is List)
      for (final r in rows)
        if (r is Map && int.tryParse('${r['trip_id']}') != null)
          UnpaidDue(
            int.parse('${r['trip_id']}'),
            r['amount']?.toString(),
            r['currency']?.toString(),
          ),
  ];
  return BookingRefusal(
    kUnpaidLastTrip,
    (m == null || m.isEmpty) ? kUnpaidFallbackMessage : m,
    canPay: byCard && details['can_retry_card'] != false,
    payTripId: first.tripId,
    payAmount: first.amount,
    payCurrency: first.currency,
    payByCard: byCard,
    dues: dues.isEmpty ? [first] : dues,
    totalAmount: details['total_amount']?.toString(),
    newCardNeeded: byCard && details['new_card_needed'] == true,
  );
}

/// One unpaid trip the refusal names: what "Pay ₹X now" pays.
@immutable
class UnpaidDue {
  const UnpaidDue(this.tripId, this.amount, this.currency);
  final int? tripId;
  final String? amount;
  final String? currency;

  /// "Pay ₹343 now", or "Pay now" without an amount.
  String get payLabel {
    final money = amount == null
        ? null
        : formatMoney(double.tryParse(amount!) ?? 0, currency);
    return money == null ? 'Pay now' : 'Pay $money now';
  }
}

/// "Rides are paused in Hyderabad right now" / "We're not in your area yet".
String bookingRefusalMessage(String code, {String? city}) {
  final hasCity = city != null && city.trim().isNotEmpty;
  if (code == kCityPaused) {
    return hasCity
        ? 'Rides are paused in $city right now. Please try again later.'
        : 'Rides are paused in your area right now. Please try again later.';
  }
  return hasCity ? "We're not in $city yet." : "We're not in your area yet.";
}

@immutable
class BookingRefusal {
  const BookingRefusal(
    this.code,
    this.message, {
    this.pickup,
    this.canPay = false,
    this.payTripId,
    this.payAmount,
    this.payCurrency,
    this.payByCard = false,
    this.dues = const [],
    this.totalAmount,
    this.newCardNeeded = false,
  });
  final String code;
  final String message;

  /// Where the rider wanted to be picked up: what "Tell me when we launch"
  /// registers. Null for refusals that offer no such button.
  final LatLng? pickup;

  /// Offer "Pay now" (unpaid last trip, card retry possible).
  final bool canPay;

  /// UNPAID_LAST_TRIP: the trip to pay now, its amount and currency.
  final int? payTripId;
  final String? payAmount;
  final String? payCurrency;

  /// A US card trip: paid by charging the saved card, not by checkout.
  final bool payByCard;

  /// India: "Pay ₹343 now" opens checkout for [payTripId].
  bool get canPayByCheckout =>
      code == kUnpaidLastTrip && !payByCard && payTripId != null;

  /// Every unpaid trip, newest first: paid one after another before booking.
  final List<UnpaidDue> dues;

  /// What "Pay" pays, in order: [dues], or the one trip named.
  List<UnpaidDue> get payDues =>
      dues.isEmpty ? [UnpaidDue(payTripId, payAmount, payCurrency)] : dues;

  /// The sum of [dues], as the server says it.
  final String? totalAmount;

  /// US: the saved card was refused outright (lost, stolen...); only another
  /// card can pay (18 Dec).
  final bool newCardNeeded;

  /// US: "Use another card" opens Stripe's sheet for what [payTripId] owes.
  bool get canPayNewCard =>
      code == kUnpaidLastTrip && payByCard && payTripId != null;

  /// "Pay ₹343 now", or "Pay now" without an amount.
  String get payLabel => UnpaidDue(payTripId, payAmount, payCurrency).payLabel;

  /// "2 unpaid rides, ₹463 in total." when there is more than one.
  String? get totalLine {
    if (dues.length < 2) return null;
    final money = totalAmount == null
        ? null
        : formatMoney(double.tryParse(totalAmount!) ?? 0, payCurrency);
    return money == null
        ? '${dues.length} unpaid rides.'
        : '${dues.length} unpaid rides, $money in total.';
  }

  bool get canAskToBeTold => code == kCityNotLive && pickup != null;
}

class BookingRefusalState extends ChangeNotifier {
  static final BookingRefusalState instance = BookingRefusalState();

  BookingRefusal? _latest;
  BookingRefusal? get latest => _latest;

  /// Records a refusal. [pickup] is used to name the city when it is one of
  /// the configured live cities.
  void report(String code, {LatLng? pickup, MarketConfigStore? store}) {
    if (!isBookingRefusalCode(code)) return;
    final city = (store ?? MarketConfigStore.instance).cityAt(pickup)?.name;
    _latest = BookingRefusal(
      code,
      bookingRefusalMessage(code, city: city),
      pickup: pickup,
    );
    notifyListeners();
  }

  /// The fare estimate said the city has not launched (`launching`): booking
  /// shows the server's own sentence and the "Tell me when we launch" button.
  void reportLaunching(String message, {LatLng? pickup}) {
    _latest = BookingRefusal(kCityNotLive, message, pickup: pickup);
    notifyListeners();
  }

  /// Records a refusal whose sentence the caller already worded (a promo code
  /// the booking could no longer apply).
  void reportMessage(String code, String message, {bool canPay = false}) {
    _latest = BookingRefusal(code, message, canPay: canPay);
    notifyListeners();
  }

  /// An unpaid trip refused the booking: the reason and "Pay ₹X now".
  void reportUnpaid(BookingRefusal refusal) {
    _latest = refusal;
    notifyListeners();
  }

  void dismiss() {
    if (_latest == null) return;
    _latest = null;
    notifyListeners();
  }
}
