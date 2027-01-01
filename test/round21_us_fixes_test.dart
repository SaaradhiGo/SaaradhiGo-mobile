// The rider failures of the round 21 US phone run (1 Jan 2027).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/core/cancel_notice.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/providers/history_provider.dart';
import 'package:saaradhigo_rider/providers/map_provider.dart';
import 'package:saaradhigo_rider/providers/remote_config_provider.dart';
import 'package:saaradhigo_rider/providers/wallet_provider.dart';
import 'package:saaradhigo_rider/screens/components/payment_pending_banner.dart';
import 'package:saaradhigo_rider/screens/home/home_screen.dart';
import 'package:saaradhigo_rider/screens/home/precise_pickup_screen.dart';
import 'package:saaradhigo_rider/screens/home/rider_flow_screens.dart';
import 'package:saaradhigo_rider/services/api_service.dart';
import 'package:saaradhigo_rider/services/favorite_location_service.dart';
import 'package:saaradhigo_rider/services/models/location_model.dart';
import 'package:saaradhigo_rider/services/models/trip_model.dart';
import 'package:saaradhigo_rider/services/ongoing_ride_notification_service.dart';
import 'package:saaradhigo_rider/services/ride_foreground_link.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';
import 'package:saaradhigo_rider/services/session_events.dart';
import 'package:saaradhigo_rider/state/ride_notifier.dart';
import 'package:saaradhigo_rider/state/ride_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'money_phase_test.dart' show FakeBackend, SeededRide;
import 'support/money_fixtures.dart';
import 'support/screen_test_harness.dart';

const _depot = LatLng(17.4600, 78.3600);

Trip _done() => Trip.fromJson({
  'id': 5,
  'status': 'completed',
  'pickup_address': 'Old pickup',
  'destination_address': 'Boise Airport, Airport Way',
  'destination_lat': 17.24,
  'destination_long': 78.43,
  'requested_at': '2027-01-01T10:00:00Z',
});

class _Places extends FavoriteLocationService {
  @override
  Future<List<FavoriteLocation>> fetchFavoriteLocations() async => [
    FavoriteLocation(
      id: 1,
      addressText: 'Mindspace',
      latitude: 17.44,
      longitude: 78.38,
      label: 'home',
    ),
  ];
}

class _Rides extends RideService {
  _Rides({this.record, this.history});
  final Map<String, dynamic>? record;
  final Completer<List<Trip>>? history;

  @override
  Future<List<Trip>> loadRideHistory({ApiService? api}) async =>
      history == null ? [_done()] : history!.future;

  @override
  Future<Map<String, dynamic>?> getTripStatus(String token, String id) async =>
      record == null ? null : {'status': 'success', 'data': record};
}

class _RouteSpy extends MapProvider {
  _RouteSpy()
    : super(favoriteLocationService: _Places(), rideService: _Rides());
  LatLng? presetPickup;

  @override
  Future<void> prepareAndCalculateRoute({
    LatLng? presetPickup,
    required String pickupName,
    required String dropPlaceId,
    String? dropName,
  }) async => this.presetPickup = presetPickup;
}

class _Ticket extends MapProvider {
  String? area;
  @override
  PlaceDetails? get pickupLocation => PlaceDetails(
    placeId: 'p',
    name: 'Far field',
    formattedAddress: '',
    latitude: 43.9,
    longitude: -116.9,
  );
  @override
  Map<String, Map<String, dynamic>> get fareEstimates => {};
  @override
  String? get outsideArea => area;
  @override
  Future<String?> addressFor(LatLng point) async => null;
}

ProviderContainer _ride(RideState state, {RideService? rides}) =>
    ProviderContainer(
      overrides: [
        rideNotifierProvider.overrideWith(() => SeededRide(state)),
        if (rides != null) rideServiceProvider.overrideWithValue(rides),
      ],
    );

Map<String, dynamic> _cancel({String? by}) => {
  'type': 'trip_status_update',
  'trip_id': 991,
  'status': 'cancel',
  'cancelled_by': ?by,
};

const _accepted = RideState(status: RideStatus.driverAccepted, tripId: '991');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    stubStartupPluginChannels();
    SharedPreferences.setMockInitialValues({'access_token': 'a'});
    CancelNoticeState.instance.clear();
  });

  testWidgets('a recent-destination chip keeps the chosen pickup', (t) async {
    usePhoneSurface(t);
    final auth = AuthProvider();
    await auth.initializationFuture;
    final map = _RouteSpy();
    await t.pumpWidget(
      wrapWithRiderProviders(
        auth: auth,
        map: map,
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => HistoryProvider()),
            ChangeNotifierProvider(create: (_) => WalletProvider()),
            ChangeNotifierProvider(create: (_) => RemoteConfigProvider()),
          ],
          child: MaterialApp.router(
            routerConfig: GoRouter(
              routes: [
                GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
                GoRoute(
                  path: '/route-map',
                  builder: (_, _) => const Scaffold(),
                ),
                GoRoute(
                  path: '/notifications',
                  builder: (_, _) => const Scaffold(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await map.fetchDynamicHomeData();
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await map.setPickupLocation(
      'current',
      defaultName: 'Boise Depot',
      presetLocation: _depot,
    );
    await t.pump();
    await t.tap(find.text('Boise Airport'));
    await t.pump();
    expect(map.presetPickup, _depot);
  });

  test('a restored card trip reads card, not the default cash', () {
    final c = _ride(
      const RideState(
        status: RideStatus.driverArrived,
        tripId: '991',
        rawResponse: {'payment_method': 'card', 'currency': 'USD'},
      ),
    );
    addTearDown(c.dispose);
    final map = MapProvider(container: c);
    expect(map.selectedPaymentMethod, 'cash');
    expect(map.tripPaymentMethod, 'card');
  });

  testWidgets('How it adds up opens to the receipt lines', (t) async {
    t.view.devicePixelRatio = 1.0;
    await t.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final c = _ride(
      const RideState(
        status: RideStatus.rideCompleted,
        tripId: '991',
        rawResponse: {
          'status': 'complete',
          'estimated_fare': '28.82',
          'currency': 'USD',
        },
      ),
    );
    addTearDown(c.dispose);
    final detail = {
      'id': 991,
      'status': 'completed',
      'currency': 'USD',
      'estimated_fare': '28.82',
      'final_fare': '30.42',
      'invoice': {
        'title': 'Receipt',
        'company': {'name': 'DeepTrics LLC'},
        'currency': 'USD',
        'breakdown': {
          'lines': [
            {'code': 'fare', 'label': 'Fare', 'amount': '27.32'},
            {'code': 'waiting', 'label': 'Waiting (4 min)', 'amount': '1.60'},
          ],
          'extras': [
            {'code': 'per_trip_fee', 'label': 'Booking fee', 'amount': '1.50'},
          ],
          'total': '30.42',
        },
      },
    };
    await t.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<MapProvider>.value(
            value: MapProvider(container: c),
          ),
          ChangeNotifierProvider<WalletProvider>.value(value: WalletProvider()),
        ],
        child: MaterialApp(
          home: RidePaymentSummaryScreen(
            rideService: RideService(
              client: FakeBackend(
                tripDetail: json(200, {'status': 'success', 'data': detail}),
              ).client,
            ),
            confirmPollInterval: Duration.zero,
          ),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.tap(find.byKey(const Key('receipt_how')));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    final lines = find.byKey(const Key('receipt_how_lines'));
    for (final text in [
      'Fare',
      'Waiting (4 min)',
      'Booking fee',
      'Ride total',
    ]) {
      expect(
        find.descendant(of: lines, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  });

  group('who cancelled', () {
    Future<CancelNotice?> after(
      Map<String, dynamic> frame, {
      Map<String, dynamic>? record,
    }) async {
      final c = _ride(_accepted, rides: _Rides(record: record));
      addTearDown(c.dispose);
      c.read(rideNotifierProvider.notifier).updateFromWebSocket(frame);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return CancelNoticeState.instance.value;
    }

    test('a driver cancel is said, and stays after the ride clears', () async {
      final n = await after(_cancel(by: 'driver'));
      expect(n?.kind, CancelKind.driver);
    });

    test('a no-show, with the fee the record names', () async {
      final n = await after(
        _cancel(by: 'driver'),
        record: {
          'cancelled_by': 'driver',
          'cancellation_reason': 'no_show',
          'cancellation_fee': '5.00',
          'currency': 'USD',
        },
      );
      expect(n?.kind, CancelKind.noShow);
      expect(n?.fee, r'$5.00');
    });

    test('the push alone asks the record who it was', () async {
      final n = await after(
        {'type': 'ride_cancelled', 'trip_id': 991},
        record: {'cancelled_by': 'driver'},
      );
      expect(n?.kind, CancelKind.driver);
    });

    test("the rider's own cancel says nothing", () async {
      expect(await after(_cancel(by: 'rider')), isNull);
      expect(
        await after(
          {'type': 'ride_cancelled', 'trip_id': 991},
          record: {'cancelled_by': 'rider'},
        ),
        isNull,
      );
    });

    testWidgets('the banner says it and closes', (t) async {
      CancelNoticeState.instance.value = const CancelNotice(
        '991',
        CancelKind.driver,
      );
      await t.pumpWidget(
        MaterialApp(
          home: CancelNoticeBanner(CancelNoticeState.instance.value!),
        ),
      );
      expect(
        find.text("Your driver cancelled. We're not charging you."),
        findsOneWidget,
      );
      await t.tap(find.text('Dismiss'));
      expect(CancelNoticeState.instance.value, isNull);
    });
  });

  testWidgets('a pickup outside the area says why on the ticket', (t) async {
    await t.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final map = _Ticket()
      ..area = 'This place is outside our service area (Treasure Valley).';
    await t.pumpWidget(
      ChangeNotifierProvider<MapProvider>.value(
        value: map,
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const PrecisePickupScreen(),
              ),
            ],
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));
    expect(
      find.textContaining(
        'Pickup location outside our service area (Treasure Valley)',
      ),
      findsOneWidget,
    );
  });

  test('sign-out clears the saved and recent places, even from a load in '
      'flight', () async {
    final history = Completer<List<Trip>>();
    final map = MapProvider(
      favoriteLocationService: _Places(),
      rideService: _Rides(history: history),
    );
    addTearDown(map.dispose);
    final loading = map.fetchDynamicHomeData();
    await Future<void>.delayed(Duration.zero);
    SessionEvents.emitSignedOut();
    history.complete([_done()]);
    await loading;
    expect(map.recentLocations, isEmpty);
    expect(map.favoriteLocations, isEmpty);
  });

  test('the ride notification keeps its text for the service, and drops it '
      'when no ride is on', () async {
    syncRideNotification(
      const RideState(
        status: RideStatus.rideStarted,
        tripId: '1',
        destinationAddress: 'Boise Airport',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final kept = await OngoingRideNotificationService.keptText();
    expect(kept?.$2, contains('Boise Airport'));
    syncRideNotification(const RideState());
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(await OngoingRideNotificationService.keptText(), isNull);
  });

  test('recovery hands its answer to the notification', () async {
    SharedPreferences.setMockInitialValues({});
    final seen = <RideStatus>[];
    final c = ProviderContainer(
      overrides: [
        rideRecoveredProvider.overrideWithValue((s) => seen.add(s.status)),
      ],
    );
    addTearDown(c.dispose);
    await c.read(rideNotifierProvider.notifier).loadInitialState();
    expect(seen, [RideStatus.none]);
  });
}
