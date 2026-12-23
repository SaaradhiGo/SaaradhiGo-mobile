import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_config.dart';
import '../services/card_hold_service.dart' show presentStripePaySheet;
import '../services/online_payment.dart';
import '../services/ride_service.dart';
import '../state/ride_state.dart';
import '../utils/money.dart' show formatMoney;
import '../l10n/current_strings.dart';

/// A completed trip the rider still pays by checkout, as the server lists it
/// (`GET /payments/unpaid/trips/`), at any age.
@immutable
class UnpaidTrip {
  const UnpaidTrip({
    required this.tripId,
    required this.amount,
    this.currency,
    this.paymentMethod,
  });

  final int tripId;
  final String amount;
  final String? currency;
  final String? paymentMethod;

  /// "Pay ₹343".
  String get payLabel {
    final money = formatMoney(double.tryParse(amount) ?? 0, currency);
    return money == null ? 'Pay now' : 'Pay $money';
  }
}

/// The server's list. US card trips are charged on the card held at booking,
/// never by checkout: the server leaves them out, and so does this.
List<UnpaidTrip> parseUnpaidTrips(Object? body) {
  final data = body is Map ? (body['data'] is Map ? body['data'] : body) : null;
  final rows = data is Map ? data['trips'] : null;
  if (rows is! List) return const [];
  return [
    for (final r in rows)
      if (r is Map &&
          int.tryParse('${r['trip_id']}') != null &&
          r['currency']?.toString().toUpperCase() != 'USD')
        UnpaidTrip(
          tripId: int.parse('${r['trip_id']}'),
          amount: '${r['amount'] ?? '0'}',
          currency: r['currency']?.toString(),
          paymentMethod: r['payment_method']?.toString(),
        ),
  ];
}

/// The sentence the rider sees once a pay attempt ends.
String unpaidPayMessage(OnlinePaymentResult r) => switch (r.outcome) {
  OnlinePaymentOutcome.paid => r.message ?? sgStringsNow().msgPaidThanks,
  OnlinePaymentOutcome.notCharged => r.message ?? kNotChargedMessage,
  OnlinePaymentOutcome.cancelled => r.message ?? sgStringsNow().paymentCanceled,
  OnlinePaymentOutcome.failed =>
    r.message ?? sgStringsNow().msgPaymentVerifyFailed,
  OnlinePaymentOutcome.confirming =>
    r.message ?? kPaymentStillConfirmingMessage,
  OnlinePaymentOutcome.unavailable ||
  OnlinePaymentOutcome.notConfigured => r.message ?? kPaymentUnavailableMessage,
};

/// The past trip the home banner offers to pay: only while no ride is in
/// progress (a live trip has its own banner and receipt).
UnpaidTrip? owedBannerTrip(RideStatus status, UnpaidTripsProvider unpaid) =>
    status == RideStatus.none ? unpaid.latest : null;

typedef UnpaidTripsFetch = Future<List<UnpaidTrip>> Function();
typedef UnpaidTripPay = Future<OnlinePaymentResult> Function(int tripId);

/// The rider's unpaid trips (home "Pay now" banner, "Your rides" Pay action)
/// and paying one through the same checkout as the receipt screen.
class UnpaidTripsProvider extends ChangeNotifier with WidgetsBindingObserver {
  /// [refreshOnResume]: read the list again whenever the app comes back to the
  /// foreground (the rider may have paid, or a trip may have ended, meanwhile).
  UnpaidTripsProvider({
    UnpaidTripsFetch? fetch,
    UnpaidTripPay? pay,
    bool refreshOnResume = false,
  }) : _fetch = fetch ?? _fetchFromServer,
       _pay = pay ?? payByCheckout,
       _observing = refreshOnResume {
    if (_observing) WidgetsBinding.instance.addObserver(this);
  }

  final bool _observing;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  final UnpaidTripsFetch _fetch;
  final UnpaidTripPay _pay;

  List<UnpaidTrip> _trips = const [];
  int? _payingTripId;

  List<UnpaidTrip> get trips => _trips;
  UnpaidTrip? get latest => _trips.isEmpty ? null : _trips.first;
  int? get payingTripId => _payingTripId;

  UnpaidTrip? forTrip(int tripId) {
    for (final t in _trips) {
      if (t.tripId == tripId) return t;
    }
    return null;
  }

  Future<void> refresh() async {
    try {
      _trips = await _fetch();
    } catch (e) {
      debugPrint('Unpaid trips not loaded: $e');
      return;
    }
    notifyListeners();
  }

  /// Opens checkout for [tripId]; returns what to tell the rider.
  Future<String?> pay(int tripId) async {
    if (_payingTripId != null) return null;
    _payingTripId = tripId;
    notifyListeners();
    try {
      final result = await _pay(tripId);
      return unpaidPayMessage(result);
    } catch (e) {
      debugPrint('Unpaid trip pay failed: $e');
      return kPaymentUnavailableMessage;
    } finally {
      _payingTripId = null;
      // The server decides what is still owed, whatever the outcome.
      await refresh();
    }
  }

  static Future<String?> _token() async =>
      (await SharedPreferences.getInstance()).getString('access_token');

  static Future<List<UnpaidTrip>> _fetchFromServer() async {
    final token = await _token();
    if (token == null || token.isEmpty) return const [];
    final response = await http
        .get(
          Uri.parse('${AppConfig.baseUrl}/payments/unpaid/trips/'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 20));
    // An older server (404) has no list: nothing to offer, as before.
    if (response.statusCode != 200) return const [];
    return parseUnpaidTrips(jsonDecode(response.body));
  }

  /// Checkout (UPI/card) for one trip, as the receipt screen opens it.
  /// US "Use another card": a one-off Stripe payment of what the trip owes,
  /// in Stripe's sheet (18 Dec).
  static Future<OnlinePaymentResult> payByNewCard(int tripId) async {
    final token = await _token();
    if (token == null) {
      return const OnlinePaymentResult(OnlinePaymentOutcome.unavailable);
    }
    return OnlinePaymentFlow(
      rides: RideService(),
      razorpay: RazorpaySdkLauncher(),
      cashfree: (_) async => null,
      stripe: presentStripePaySheet,
    ).pay(token: token, tripId: tripId);
  }

  static Future<OnlinePaymentResult> payByCheckout(int tripId) async {
    final token = await _token();
    if (token == null) {
      return const OnlinePaymentResult(OnlinePaymentOutcome.unavailable);
    }
    // India pays through Razorpay; a Cashfree order is not opened from here.
    return OnlinePaymentFlow(
      rides: RideService(),
      razorpay: RazorpaySdkLauncher(),
      cashfree: (_) async => null,
    ).pay(token: token, tripId: tripId);
  }
}
