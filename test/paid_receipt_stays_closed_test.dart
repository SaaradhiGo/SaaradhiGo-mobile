/// "Payment not done yet" after the rider paid (15 Dec item 3).
///
/// The rider pays and closes the receipt. The server's `payment_status` can
/// still read `pending` for a few seconds after that: a USA card is captured
/// by a task after the trip completes (card_hold.capture_for_trip), a Razorpay
/// payment left `authorized` settles by webhook, cash waits for the driver.
/// Recovery (app start or resume, `/ride/active/` returns trips completed in
/// the last hour) mapped every not-yet-settled completed trip to "payment
/// pending", so the rider landed on "Your last ride is waiting for payment"
/// and was sent back to pay. A closed receipt now stays closed unless the
/// server says the payment FAILED.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:saaradhigo_rider/core/app_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/providers/map_provider.dart';
import 'package:saaradhigo_rider/services/fare_service.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';
import 'package:saaradhigo_rider/state/ride_notifier.dart';
import 'package:saaradhigo_rider/state/ride_state.dart';
import 'package:saaradhigo_rider/ui/payment_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoRideService implements RideService {
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Answers the two reads `syncStateFromBackend` makes with [trip].
class _TripReads implements RideService {
  _TripReads(this.trip);
  final Map<String, dynamic> trip;

  @override
  Future<Map<String, dynamic>?> getTripStatus(String token, String id) async =>
      {'status': 'success', 'data': trip};

  @override
  Future<Map<String, dynamic>?> getTripDetails(String token, String id) async =>
      {'status': 'success', 'data': trip};

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _completed(String paymentStatus, {Map? cardHeld}) => {
  'id': 301,
  'status': 'completed',
  'payment_status': paymentStatus,
  'payment_method': cardHeld == null ? 'upi' : 'card',
  'card_held': ?cardHeld,
  'final_fare': '22.15',
  'currency': 'USD',
  'is_active': false,
  'recovery': 'recently_completed',
};

Future<RideState> _recoverActive(Map<String, dynamic> trip) async {
  final c = ProviderContainer(
    overrides: [rideServiceProvider.overrideWithValue(_NoRideService())],
  );
  addTearDown(c.dispose);
  await c.read(rideNotifierProvider.notifier).syncStateFromActiveTripResponse({
    'status': 'success',
    'data': trip,
  });
  return c.read(rideNotifierProvider);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'access_token': 't'});
    await SharedPreferences.getInstance();
  });

  group('a receipt the rider closed', () {
    setUp(() => ClosedReceipts.add('301'));

    test('US card, capture still running: nothing to pay, no banner', () async {
      final s = await _recoverActive(
        _completed('pending', cardHeld: {'status': 'authorised'}),
      );
      expect(s.status, RideStatus.none);
    });

    test('online payment settling by webhook: no banner', () async {
      final s = await _recoverActive(_completed('processing'));
      expect(s.status, RideStatus.none);
    });

    test(
      'the same through the saved-trip path (syncStateFromBackend)',
      () async {
        final c = ProviderContainer(
          overrides: [
            rideServiceProvider.overrideWithValue(
              _TripReads(
                _completed('pending', cardHeld: {'status': 'captured'}),
              ),
            ),
          ],
        );
        addTearDown(c.dispose);
        await c.read(rideNotifierProvider.notifier).syncStateFromBackend('301');
        expect(c.read(rideNotifierProvider).status, RideStatus.none);
      },
    );

    test('a payment that FAILED is still owed: payment pending', () async {
      final s = await _recoverActive(
        _completed('failed', cardHeld: {'status': 'failed'}),
      );
      expect(s.status, RideStatus.paymentPending);
    });
  });

  test('a closed receipt is per server: the same trip id elsewhere is not '
      'closed', () async {
    addTearDown(() => AppConfig.hostOverride = null);
    AppConfig.hostOverride = 'https://api.in-market.test/api/v1';
    await ClosedReceipts.add('301');
    expect(await ClosedReceipts.contains('301'), isTrue);

    // Signed in to another market's server: its trip 301 is another trip.
    AppConfig.hostOverride = 'https://api.us-market.test/api/v1';
    expect(await ClosedReceipts.contains('301'), isFalse);
    final s = await _recoverActive(_completed('pending'));
    expect(s.status, RideStatus.paymentPending);

    AppConfig.hostOverride = 'https://api.in-market.test/api/v1';
    expect(await ClosedReceipts.contains('301'), isTrue);
  });

  test('a receipt never closed still opens as payment pending', () async {
    final s = await _recoverActive(_completed('pending'));
    expect(s.status, RideStatus.paymentPending);
  });

  test('closedReceiptStaysClosed and settledOnline read the trip record', () {
    expect(closedReceiptStaysClosed(_completed('pending')), isTrue);
    expect(closedReceiptStaysClosed(_completed('completed')), isTrue);
    expect(closedReceiptStaysClosed(_completed('failed')), isFalse);
    expect(closedReceiptStaysClosed({'status': 'in_progress'}), isFalse);
    expect(closedReceiptStaysClosed(null), isFalse);

    expect(
      settledOnline({
        'status': 'completed',
        'payment_status': 'completed',
        'payment_method': 'online',
      }),
      isTrue,
    );
    expect(
      settledOnline({
        'status': 'completed',
        'payment_status': 'completed',
        'payment_method': 'cash',
      }),
      isFalse,
    );
    expect(
      settledOnline({
        'status': 'completed',
        'payment_status': 'processing',
        'payment_method': 'online',
      }),
      isFalse,
    );
  });

  // Item 4 at booking: a pickup whose market has no gateway lists only cash,
  // and the sheet now says why.
  group('Pay by sheet', () {
    Future<MapProvider> providerWith(Map<String, dynamic> payment) async {
      final p = MapProvider(fareService: _Options(payment));
      await p.loadPaymentOptions(const LatLng(17.385, 78.4867));
      return p;
    }

    Future<void> openSheet(WidgetTester t, MapProvider p) async {
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showPaymentPicker(context, p),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    testWidgets('no gateway configured: says so and offers cash', (t) async {
      final p = await providerWith({
        'methods': ['cash'],
        'default': 'cash',
        'online_unavailable_reason': 'gateway_not_configured',
      });
      await openSheet(t, p);
      expect(
        find.text(
          "Online payment isn't available here yet. You can pay in cash.",
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('pay_cash')), findsOneWidget);
    });

    testWidgets('online available: no such line', (t) async {
      final p = await providerWith({
        'methods': ['upi', 'card', 'cash'],
        'default': 'cash',
        'online_unavailable_reason': '',
      });
      await openSheet(t, p);
      expect(find.byKey(const Key('pay_online_unavailable')), findsNothing);
    });
  });
}

class _Options extends FareService {
  _Options(this.payment);
  final Map<String, dynamic> payment;

  @override
  Future<Map<String, dynamic>?> bookingOptions(double lat, double lng) async =>
      {'payment': payment};
}
