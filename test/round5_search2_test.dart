import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' as rp;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/providers/map_provider.dart';
import 'package:saaradhigo_rider/screens/home/rider_flow_screens.dart';
import 'package:saaradhigo_rider/services/fare_service.dart';
import 'package:saaradhigo_rider/services/map_service.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';
import 'package:saaradhigo_rider/services/websocket_service.dart';
import 'package:saaradhigo_rider/state/ride_notifier.dart';
import 'package:saaradhigo_rider/state/ride_state.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';
import 'package:saaradhigo_rider/ui/sg_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Ride implements RideService {
  Map<String, dynamic>? active;
  Map<String, dynamic>? status;
  @override
  Future<Map<String, dynamic>?> fetchActiveTrip(String token) async => active;
  @override
  Future<Map<String, dynamic>?> getTripStatus(String t, String id) async =>
      status;
  @override
  noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Loc extends Fake implements LocationService {
  @override
  Future<Map<String, dynamic>?> getDirections({
    required LatLng origin,
    required LatLng destination,
  }) async => {
    'distance': '5.0 km',
    'duration': '10 mins',
    'bounds': {
      'southwest': {'lat': 0.0, 'lng': 0.0},
      'northeast': {'lat': 1.0, 'lng': 1.0},
    },
    'polylineCoordinates': [origin, destination],
  };
}

class _Fare extends Fake implements FareService {
  @override
  String? lastOutsideArea;
  @override
  Future<List<String>?> vehicleTypesAt(double lat, double lng) async => [
    'sedan',
  ];
  @override
  Future<Map<String, dynamic>?> estimateFare({
    required double pickupLat,
    required double pickupLng,
    required double destinationLat,
    required double destinationLng,
    required double distanceKm,
    required int durationMin,
    required String vehicleType,
  }) async => {
    'estimated_fare': '100.00',
    'vehicle_type': vehicleType,
    'quote_id': 'q-fresh',
  };
}

class _Ws implements WebSocketService {
  int booked = 0;
  @override
  Stream<Map<String, dynamic>> get eventStream => const Stream.empty();
  @override
  noSuchMethod(Invocation i) => null;
  String? bookedType;
  @override
  void requestRide({
    required String token,
    required double pickupLat,
    required double pickupLng,
    required double destinationLat,
    required double destinationLng,
    required double distanceKm,
    required int durationMin,
    required String vehicleType,
    required String pickupAddress,
    required String destinationAddress,
    required String paymentMethod,
    String? promoCode,
    String? quoteId,
    int? cardHoldId,
    String? passengerName,
    String? passengerPhone,
  }) {
    booked++;
    bookedType = vehicleType;
  }
}

void main() {
  setUp(() => SgAppearance.instance.apply());

  group('restart after the server ended the search', () {
    test(
      'a just-finished previous trip does not hide it (trip 1461)',
      () async {
        SharedPreferences.setMockInitialValues({
          'access_token': 't',
          'active_trip_id': '1461',
          'searching_trip_id': '1461',
        });
        final svc = _Ride()
          // /ride/active/ answers with the trip completed in the last hour.
          ..active = {
            'status': 'success',
            'data': {
              'id': 1458,
              'status': 'completed',
              'payment_status': 'completed',
            },
          }
          ..status = {
            'status': 'success',
            'data': {'id': 1461, 'status': 'cancelled'},
          };
        final c = rp.ProviderContainer(
          overrides: [rideServiceProvider.overrideWithValue(svc)],
        );
        addTearDown(c.dispose);
        await c.read(rideNotifierProvider.notifier).loadInitialState();
        final s = c.read(rideNotifierProvider);
        expect(s.status, RideStatus.searchingDriver);
        expect(s.searchFailure, kNoDriverMessage);
      },
    );

    test('writes of a new booking are not undone by older ones', () async {
      SharedPreferences.setMockInitialValues({'access_token': 't'});
      final c = rp.ProviderContainer(
        overrides: [rideServiceProvider.overrideWithValue(_Ride())],
      );
      addTearDown(c.dispose);
      final n = c.read(rideNotifierProvider.notifier);
      n.setSearching(vehicleType: 'sedan');
      n.updateFromWebSocket({'type': 'trip_created', 'trip_id': 1461});
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('searching_trip_id'), '1461');
    });
  });

  group('the restored "No drivers nearby" screen', () {
    late rp.ProviderContainer c;
    late _Ws ws;
    late MapProvider mp;

    Future<void> pump(WidgetTester tester, {bool places = true}) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'access_token': 't'});
      ws = _Ws();
      c = rp.ProviderContainer(
        overrides: [
          rideServiceProvider.overrideWithValue(_Ride()),
          webSocketServiceProvider.overrideWithValue(ws),
        ],
      );
      addTearDown(c.dispose);
      mp = MapProvider(
        container: c,
        locationService: _Loc(),
        fareService: _Fare(),
      );
      final n = c.read(rideNotifierProvider.notifier);
      // What a restart leaves: the restored trip, an ended search, and a
      // booking provider that knows nothing.
      n.setSearching(
        pickup: !places
            ? null
            : PlaceDetails(
                placeId: 'p',
                name: 'Pickup',
                formattedAddress: 'Pickup',
                latitude: 17.44,
                longitude: 78.38,
              ),
        drop: PlaceDetails(
          placeId: 'd',
          name: 'Drop',
          formattedAddress: 'Drop',
          latitude: 17.5,
          longitude: 78.4,
        ),
        vehicleType: 'sedan',
      );
      n.failSearch(kNoDriverMessage);
      final router = GoRouter(
        initialLocation: '/searching-driver',
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const Text('home page')),
          GoRoute(path: '/route-map', builder: (_, _) => const Text('fares')),
          GoRoute(
            path: '/set-destination',
            builder: (_, _) => const Text('destination search'),
          ),
          GoRoute(
            path: '/searching-driver',
            builder: (_, _) => const SearchingDriverScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        rp.UncontrolledProviderScope(
          container: c,
          child: ChangeNotifierProvider<MapProvider>.value(
            value: mp,
            child: MaterialApp.router(routerConfig: router),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('Close goes Home', (tester) async {
      await pump(tester);
      expect(find.byKey(const Key('no_driver_heading')), findsOneWidget);
      await tester.tap(find.byType(SgMapButton).first);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('home page'), findsOneWidget);
    });

    Future<void> tryAgain(WidgetTester tester) async {
      await tester.ensureVisible(
        find.byKey(const Key('no_driver_keep_looking')),
      );
      await tester.tap(find.byKey(const Key('no_driver_keep_looking')));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets(
      'Try again opens the fares for the same trip, booking nothing',
      (tester) async {
        await pump(tester);
        await tryAgain(tester);
        expect(find.text('fares'), findsOneWidget);
        expect(ws.booked, 0, reason: 'no blind re-book from the notice');
        expect(mp.pickupLocation?.latitude, 17.44);
        expect(mp.dropLocation?.latitude, 17.5);
        expect(mp.selectedVehicleType, 'sedan');
        // The fares are asked for again.
        expect(mp.fareEstimates['sedan']?['quote_id'], 'q-fresh');
      },
    );

    testWidgets(
      'with no pickup restored it falls back to the destination search',
      (tester) async {
        await pump(tester, places: false);
        await tryAgain(tester);
        expect(find.text('destination search'), findsOneWidget);
        expect(ws.booked, 0);
      },
    );
  });
}
