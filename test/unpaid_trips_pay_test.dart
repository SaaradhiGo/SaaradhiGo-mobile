/// 17 Dec (QA rider 69, trip 1426): an online trip left unpaid stays payable
/// at any age, from the home banner and from "Your rides", through the same
/// checkout as the receipt. US card trips (held at booking) are never offered.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/providers/history_provider.dart';
import 'package:saaradhigo_rider/providers/map_provider.dart';
import 'package:saaradhigo_rider/providers/notification_provider.dart';
import 'package:saaradhigo_rider/providers/unpaid_trips_provider.dart';
import 'package:saaradhigo_rider/screens/components/payment_pending_banner.dart';
import 'package:saaradhigo_rider/screens/home/history_screen.dart';
import 'package:saaradhigo_rider/services/models/trip_model.dart';
import 'package:saaradhigo_rider/services/online_payment.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';
import 'package:saaradhigo_rider/state/ride_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/money_fixtures.dart';
import 'support/screen_test_harness.dart';

class _Checkout implements RazorpayLauncher {
  int opened = 0;
  @override
  Future<CheckoutResult> open(RazorpayOrder order) async {
    opened++;
    return const CheckoutSuccess(
      orderId: 'order_TestPlaceholder01',
      paymentId: 'pay_TestPlaceholder01',
      signature: 'sig_placeholder',
    );
  }
}

/// create-order and verify answered from a script.
OnlinePaymentFlow _flow(
  _Checkout checkout, {
  required http.Response createOrder,
  http.Response? verify,
}) => OnlinePaymentFlow(
  rides: RideService(
    client: MockClient((r) async {
      if (r.url.path.endsWith('/payments/create-order/')) return createOrder;
      if (r.url.path.endsWith('/payments/verify/')) return verify!;
      return json(404, failure('NOT_FOUND', 'unscripted'));
    }),
  ),
  razorpay: checkout,
  cashfree: (_) async => null,
  pollInterval: Duration.zero,
);

const _laterRefund =
    'This trip was already paid. This payment will be refunded to you.';

/// The server's list: trip 1426 (₹343, completed days ago) and a US row the
/// server never sends, which the app drops all the same.
Map<String, Object?> _serverList({bool paid = false}) => {
  'status': 'success',
  'data': {
    'trips': [
      if (!paid)
        {
          'trip_id': 1426,
          'amount': '343.00',
          'currency': 'INR',
          'payment_method': 'card',
          'completed_at': '2026-12-14T10:00:00+05:30',
        },
      {
        'trip_id': 77,
        'amount': '18.40',
        'currency': 'USD',
        'payment_method': 'card',
      },
    ],
  },
};

class _Rides extends HistoryProvider {
  _Rides(this._rows);
  final List<Trip> _rows;
  @override
  List<Trip> get trips => _rows;
  @override
  Future<void> fetchHistory() async {}
}

Trip _trip(int id, String currency) => Trip.fromJson({
  'id': id,
  'currency': currency,
  'final_fare': currency == 'USD' ? '18.40' : '343.00',
  'status': 'completed',
  'pickup_address': 'Banjara Hills',
  'destination_address': 'Hitech City',
  'created_at': '2026-12-14T09:30:00+05:30',
});

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'access_token': 't'}));

  test('the list keeps the server\'s India trips and drops US card rows', () {
    final trips = parseUnpaidTrips(_serverList());
    expect(trips.map((t) => t.tripId), [1426]);
    expect(trips.single.payLabel, 'Pay ₹343');
  });

  test('the banner trip shows only while no ride is in progress', () async {
    final unpaid = UnpaidTripsProvider(
      fetch: () async => parseUnpaidTrips(_serverList()),
    );
    await unpaid.refresh();
    expect(owedBannerTrip(RideStatus.none, unpaid)?.tripId, 1426);
    expect(owedBannerTrip(RideStatus.rideStarted, unpaid), isNull);
    expect(owedBannerTrip(RideStatus.paymentPending, unpaid), isNull);
  });

  testWidgets('a trip unpaid for days: the banner pays it by checkout', (
    tester,
  ) async {
    var paid = false;
    final opened = <int>[];
    final unpaid = UnpaidTripsProvider(
      fetch: () async => parseUnpaidTrips(_serverList(paid: paid)),
      pay: (id) async {
        opened.add(id);
        paid = true;
        return const OnlinePaymentResult(OnlinePaymentOutcome.paid);
      },
    );
    await unpaid.refresh();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: unpaid,
        child: MaterialApp(
          home: Scaffold(
            body: Consumer<UnpaidTripsProvider>(
              builder: (context, u, _) {
                final owed = owedBannerTrip(RideStatus.none, u);
                if (owed == null) return const SizedBox.shrink();
                return PaymentPendingBanner(
                  message: 'A past ride is waiting for payment',
                  actionLabel: owed.payLabel,
                  onOpen: () => payUnpaidTrip(context, u, owed.tripId),
                );
              },
            ),
          ),
        ),
      ),
    );
    expect(find.text('A past ride is waiting for payment'), findsOneWidget);
    await tester.tap(find.text('Pay ₹343'));
    await tester.pumpAndSettle();
    expect(opened, [1426]);
    expect(find.text('Paid. Thank you.'), findsOneWidget);
    expect(find.text('A past ride is waiting for payment'), findsNothing);
  });

  testWidgets('"Your rides": Pay ₹343 on the unpaid trip only, never on US', (
    tester,
  ) async {
    final opened = <int>[];
    final unpaid = UnpaidTripsProvider(
      fetch: () async => parseUnpaidTrips(_serverList()),
      pay: (id) async {
        opened.add(id);
        return const OnlinePaymentResult(OnlinePaymentOutcome.cancelled);
      },
    );
    await unpaid.refresh();
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(412, 1400));
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<HistoryProvider>.value(
            value: _Rides([
              _trip(1426, 'INR'),
              _trip(77, 'USD'),
              _trip(9, 'INR'),
            ]),
          ),
          ChangeNotifierProvider<UnpaidTripsProvider>.value(value: unpaid),
          ChangeNotifierProvider<MapProvider>(create: (_) => MapProvider()),
          ChangeNotifierProvider<NotificationProvider>.value(
            value: NotificationProvider(
              notificationService: FakeNotificationService(),
            ),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: HistoryScreen())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pay_trip_1426')), findsOneWidget);
    expect(find.byKey(const Key('pay_trip_77')), findsNothing);
    expect(find.byKey(const Key('pay_trip_9')), findsNothing);
    await tester.tap(find.byKey(const Key('pay_trip_1426')));
    await tester.pumpAndSettle();
    expect(opened, [1426]);
    expect(find.text('Payment cancelled.'), findsOneWidget);
    // Still owed: the action stays.
    expect(find.byKey(const Key('pay_trip_1426')), findsOneWidget);
  });

  test('a second tap while paying opens no second checkout', () async {
    final gate = Completer<OnlinePaymentResult>();
    var calls = 0;
    final unpaid = UnpaidTripsProvider(
      fetch: () async => parseUnpaidTrips(_serverList()),
      pay: (_) {
        calls++;
        return gate.future;
      },
    );
    await unpaid.refresh();
    final first = unpaid.pay(1426);
    expect(unpaid.payingTripId, 1426);
    expect(await unpaid.pay(1426), isNull);
    gate.complete(const OnlinePaymentResult(OnlinePaymentOutcome.cancelled));
    expect(await first, 'Payment cancelled.');
    expect(calls, 1);
    expect(unpaid.payingTripId, isNull);
  });

  test('verify ALREADY_PAID (paid by an earlier checkout): the server\'s '
      'message, not "verification failed"', () async {
    final result = await _flow(
      _Checkout(),
      createOrder: json(201, razorpayOrder()),
      verify: json(409, failure('ALREADY_PAID', _laterRefund)),
    ).pay(token: 't', tripId: 991);
    expect(result.outcome, OnlinePaymentOutcome.paid);
    expect(unpaidPayMessage(result), _laterRefund);
  });

  test('create-order ALREADY_PAID: paid, and no checkout opens', () async {
    final checkout = _Checkout();
    const said = 'This trip is already paid. You will not be charged again.';
    final result = await _flow(
      checkout,
      createOrder: json(409, failure('ALREADY_PAID', said)),
    ).pay(token: 't', tripId: 1426);
    expect(checkout.opened, 0);
    expect(result.outcome, OnlinePaymentOutcome.paid);
    expect(unpaidPayMessage(result), said);
  });

  testWidgets('the list is read again when the app returns to the foreground', (
    tester,
  ) async {
    var reads = 0;
    final unpaid = UnpaidTripsProvider(
      fetch: () async {
        reads++;
        return const [];
      },
      refreshOnResume: true,
    );
    addTearDown(unpaid.dispose);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(reads, 1);
  });
}
