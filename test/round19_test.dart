// QA round 19, rider: state recovery, who's riding, chat and notification
// routes, and the text-offers consent.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:saaradhigo_rider/core/passenger.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/navigation/chat_presence.dart';
import 'package:saaradhigo_rider/navigation/notification_routes.dart';
import 'package:saaradhigo_rider/navigation/ride_navigation_handler.dart';
import 'package:saaradhigo_rider/services/models/notification_model.dart';
import 'package:saaradhigo_rider/services/notification_preferences_service.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';
import 'package:saaradhigo_rider/services/websocket_service.dart';
import 'package:saaradhigo_rider/state/ride_notifier.dart';
import 'package:saaradhigo_rider/state/ride_state.dart';
import 'package:saaradhigo_rider/ui/whos_riding_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A container whose server answers `/ride/active/` with [active].
ProviderContainer _server(http.Response Function() active) {
  final client = MockClient((request) async {
    if (request.url.path.endsWith('/ride/active/')) return active();
    return http.Response('{}', 404);
  });
  final c = ProviderContainer(
    overrides: [
      rideServiceProvider.overrideWithValue(RideService(client: client)),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

http.Response _trip(String status, {String? passenger}) => http.Response(
  jsonEncode({
    'status': 'success',
    'data': {
      'id': 7,
      'status': status,
      'is_active': status != 'completed',
      'payment_status': 'pending',
      'driver_rating': 4.9,
      'passenger_name': ?passenger,
    },
  }),
  200,
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'access_token': 't'});
    ChatPresence.reset();
  });

  group('8: every launch shows where the ride is', () {
    const states = {
      'requested': (RideStatus.searchingDriver, '/searching-driver'),
      'accepted': (RideStatus.driverAccepted, '/driver-found'),
      'reached': (RideStatus.driverArrived, '/driver-found'),
      'in_progress': (RideStatus.rideStarted, '/tracking'),
      'completed': (RideStatus.paymentPending, null),
    };
    for (final e in states.entries) {
      test('${e.key} from /ride/active/', () async {
        final c = _server(() => _trip(e.key, passenger: 'Asha'));
        await c.read(rideNotifierProvider.notifier).loadInitialState();
        final s = c.read(rideNotifierProvider);
        expect(s.status, e.value.$1);
        expect(s.tripId, '7');
        expect(s.rawResponse?['passenger_name'], 'Asha');
        expect(RideNavigationHandler.rideScreenFor(s.status), e.value.$2);
      });
    }

    test('a server that cannot be reached clears nothing', () async {
      var down = false;
      final c = _server(
        () => down ? http.Response('', 502) : _trip('accepted'),
      );
      final n = c.read(rideNotifierProvider.notifier);
      await n.loadInitialState();
      down = true;
      await n.loadInitialState();
      expect(c.read(rideNotifierProvider).status, RideStatus.driverAccepted);
    });

    testWidgets('a ride found on Home opens its own screen', (tester) async {
      final c = _server(() => _trip('accepted'));
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const Text('home')),
          GoRoute(
            path: '/driver-found',
            builder: (_, _) => const Text('driver found'),
          ),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: RideNavigationHandler(
            router: router,
            child: MaterialApp.router(routerConfig: router),
          ),
        ),
      );
      await tester.runAsync(
        () => c.read(rideNotifierProvider.notifier).loadInitialState(),
      );
      await tester.pumpAndSettle();
      expect(find.text('driver found'), findsOneWidget);
    });
  });

  group("9: who's riding", () {
    test('asked only when the pickup is away from the rider', () {
      const me = LatLng(17.4000, 78.4000);
      expect(pickupIsAway(const LatLng(17.4005, 78.4000), me), isFalse);
      expect(pickupIsAway(const LatLng(17.4030, 78.4000), me), isTrue);
      expect(pickupIsAway(const LatLng(17.4030, 78.4000), null), isFalse);
    });

    test('the mobile number is checked for the market', () {
      expect(passengerPhoneE164('98765 43210', 'IN'), '+919876543210');
      expect(passengerPhoneE164('+91 98765-43210', 'IN'), '+919876543210');
      expect(passengerPhoneE164('12345 67890', 'IN'), isNull);
      expect(passengerPhoneE164('98765', 'IN'), isNull);
      expect(passengerPhoneE164('(208) 555-0123', 'US'), '+12085550123');
      expect(passengerPhoneE164('1 208 555 0123', 'US'), '+12085550123');
      expect(passengerPhoneE164('20855501234', 'US'), isNull);
      expect(passengerPhoneE164('abc2085550123', 'US'), isNull);
    });

    test('the booking carries the passenger, and nothing for Me', () {
      Map<String, dynamic> frame({String? name, String? phone}) =>
          WebSocketService.buildRideRequestPayload(
            pickupLat: 1,
            pickupLng: 2,
            destinationLat: 3,
            destinationLng: 4,
            distanceKm: 5,
            durationMin: 6,
            vehicleType: 'sedan',
            pickupAddress: 'a',
            destinationAddress: 'b',
            paymentMethod: 'cash',
            passengerName: name,
            passengerPhone: phone,
          );
      final other = frame(name: 'Asha', phone: '+919876543210');
      expect(other['passenger_name'], 'Asha');
      expect(other['passenger_phone'], '+919876543210');
      expect(frame().containsKey('passenger_name'), isFalse);
      expect(frame().containsKey('passenger_phone'), isFalse);
    });

    testWidgets('the sheet refuses a bad entry and returns a good one', (
      tester,
    ) async {
      RidingAnswer? answer;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => answer = await showWhosRidingSheet(
                  context,
                  countryCode: 'IN',
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('riding_other')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('riding_continue')));
      await tester.pumpAndSettle();
      expect(find.text('Enter their name.'), findsOneWidget);
      expect(find.text('Enter a 10-digit mobile number.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('passenger_name')), 'Asha');
      await tester.enterText(
        find.byKey(const Key('passenger_phone')),
        '9876543210',
      );
      await tester.tap(find.byKey(const Key('riding_continue')));
      await tester.pumpAndSettle();
      expect(answer?.passenger?.phone, '+919876543210');
    });
  });

  group('10 and notification taps', () {
    test('never a blank page', () {
      expect(notificationLocation(tripId: '7'), '/trip/7');
      expect(
        notificationLocation(tripId: '7', event: 'trip.chat_message'),
        '/chat/7',
      );
      expect(notificationLocation(event: 'something.new'), '/notifications');
      expect(notificationLocation(tripId: 'x'), '/notifications');
    });

    test('the list item carries its trip and event', () {
      final n = NotificationModel.fromJson({
        'id': 1,
        'created_at': '2026-12-31T10:00:00Z',
        'notif_type': 'trip',
        'trip_id': 7,
        'data': {'event': 'trip.chat_message'},
      }).read();
      expect((n.tripId, n.event, n.isRead), ('7', 'trip.chat_message', true));
    });

    test('a message is announced once, and not while its chat is open', () {
      expect(ChatPresence.claimNotice(7), isTrue);
      expect(ChatPresence.claimNotice(7), isFalse);
      ChatPresence.open(8);
      expect(ChatPresence.claimNotice(8), isFalse);
      ChatPresence.close(8);
      expect(ChatPresence.claimNotice(8), isTrue);
    });
  });

  group('11: text offers consent', () {
    Future<Map<String, dynamic>> sent(String channel, bool on) async {
      late Map<String, dynamic> body;
      final service = NotificationPreferencesService(
        client: MockClient((r) async {
          body = jsonDecode(r.body) as Map<String, dynamic>;
          return http.Response('{}', 200);
        }),
      );
      await service.save(
        't',
        channel: channel,
        category: 'promotional',
        optedIn: on,
      );
      return (body['preferences'] as List).single as Map<String, dynamic>;
    }

    test('switching it on names the wording shown', () async {
      expect((await sent('sms', true))['wording_version'], 'sms-marketing-v1');
      expect(
        (await sent('sms', false)).containsKey('wording_version'),
        isFalse,
      );
      expect(
        (await sent('email', true)).containsKey('wording_version'),
        isFalse,
      );
    });
  });
}
