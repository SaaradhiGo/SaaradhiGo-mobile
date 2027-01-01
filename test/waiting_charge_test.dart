// QA round 20: the pickup waiting countdown, the "charge has started" notice,
// and the waiting line on a past trip.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:saaradhigo_rider/screens/home/trip_detail_screen.dart';
import 'package:saaradhigo_rider/services/models/waiting_charge.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';
import 'package:saaradhigo_rider/services/waiting_push.dart';
import 'package:saaradhigo_rider/state/ride_state.dart';
import 'package:saaradhigo_rider/widgets/waiting_notice.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _arrived = DateTime.utc(2026, 12, 31, 10);

Map<String, dynamic> _trip({
  String rate = '2',
  String currency = 'INR',
  String? from,
  String? amount,
}) => {
  'waiting': {
    'free_minutes': 3,
    'per_minute': rate == '0' ? '0.00' : rate,
    'per_minute_words': currency == 'INR' ? '₹$rate' : '\$$rate',
    'amount_words': amount == null ? null : '₹2',
    'currency': currency,
    'charging_from':
        from ?? _arrived.add(const Duration(minutes: 3)).toIso8601String(),
    'minutes': amount == null ? null : 1,
    'amount': amount,
  },
};

void main() {
  late DateTime clock;
  setUp(resetWaitingAnnouncements);

  Future<void> pump(WidgetTester t, Map<dynamic, dynamic>? Function() trip) =>
      t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WaitingNotice(
              tripId: '7',
              loadTrip: () async => trip(),
              now: () => clock,
            ),
          ),
        ),
      );

  Future<void> advance(WidgetTester t, Duration d) async {
    clock = clock.add(d);
    await t.pump(d);
  }

  testWidgets('counts the free time down, then says the charge started, once', (
    t,
  ) async {
    clock = _arrived.add(const Duration(seconds: 47));
    await pump(t, _trip);
    await t.pump();
    expect(find.text('Free waiting: 2:13 left'), findsOneWidget);
    await advance(t, const Duration(seconds: 1));
    expect(find.text('Free waiting: 2:12 left'), findsOneWidget);
    await advance(t, const Duration(minutes: 3));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('waiting_started')), findsOneWidget);
    // The line on the sheet and the banner.
    expect(find.text('Waiting charge has started: ₹2/min'), findsNWidgets(2));
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
    expect(find.text('Waiting charge has started: ₹2/min'), findsOneWidget);
  });

  testWidgets('opened after the start: the started state, no banner', (
    t,
  ) async {
    clock = _arrived.add(const Duration(minutes: 5));
    await pump(t, () => _trip(currency: 'USD', rate: '0.40'));
    await t.pumpAndSettle();
    expect(find.text('Waiting charge has started: \$0.40/min'), findsOneWidget);
  });

  testWidgets('asks again until the server has the arrival time', (t) async {
    clock = _arrived;
    var reads = 0;
    await pump(t, () => _trip(from: ++reads == 1 ? '' : null));
    await t.pump();
    expect(find.byType(Text), findsNothing);
    await t.pump(const Duration(seconds: 10));
    await t.pump();
    expect(find.byKey(const Key('waiting_free')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('nothing when there is no charge', (t) async {
    clock = _arrived;
    for (final trip in [
      <String, dynamic>{'waiting': null},
      _trip(rate: '0'),
    ]) {
      await t.pumpWidget(const SizedBox());
      await pump(t, () => trip);
      await t.pumpAndSettle();
      expect(find.byType(Text), findsNothing);
    }
    expect(WaitingCharge.fromTrip(_trip(amount: '0'))!.billed, isNull);
  });

  testWidgets('the push announces the charge on the open trip, once', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({'access_token': 'placeholder'});
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode({'status': 'success', 'data': _trip()}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    late BuildContext context;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    Future<void> push(String trip) async {
      await onWaitingStartedPush(
        {'type': kWaitingStartedPush, 'trip_id': trip},
        ride: const RideState(status: RideStatus.driverArrived, tripId: '7'),
        rideService: RideService(client: client),
        context: context,
      );
      await t.pump();
    }

    await push('8'); // another trip: nothing
    expect(find.byType(SnackBar), findsNothing);
    await push('7');
    expect(find.text('Waiting charge has started: ₹2/min'), findsOneWidget);
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
    await push('7');
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a past trip shows Waiting and the charged total', (t) async {
    SharedPreferences.setMockInitialValues({'access_token': 'placeholder'});
    final client = MockClient((request) async {
      final details = request.url.path.endsWith('/details/');
      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {
            'status': 'completed',
            'currency': 'INR',
            'estimated_fare': '596.00',
            if (!details) ...{
              'total_charged': '598.00',
              ..._trip(amount: '2.00'),
            },
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    await t.pumpWidget(
      MaterialApp(
        home: TripDetailScreen(
          tripId: 7,
          rideService: RideService(client: client),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('trip_waiting_line')), findsOneWidget);
    expect(find.text('₹598'), findsOneWidget);
    expect(find.text('₹2'), findsOneWidget);
    expect(find.text('₹596'), findsNothing);
  });
}
