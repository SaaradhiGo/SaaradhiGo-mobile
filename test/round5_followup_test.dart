import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:saaradhigo_rider/core/pricing/quote_lock.dart';
import 'package:saaradhigo_rider/navigation/ride_navigation_handler.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';
import 'package:saaradhigo_rider/services/websocket_service.dart';
import 'package:saaradhigo_rider/state/ride_notifier.dart';
import 'package:saaradhigo_rider/state/ride_state.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';
import 'package:saaradhigo_rider/ui/sg_text.dart';
import 'package:saaradhigo_rider/ui/sg_tokens.dart';
import 'package:saaradhigo_rider/ui/sg_widgets.dart';
import 'package:saaradhigo_rider/ui/trip_t2_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _Ride implements RideService {
  Map<String, dynamic>? active;
  Map<String, dynamic>? status;
  Map<String, dynamic>? details;

  @override
  Future<Map<String, dynamic>?> fetchActiveTrip(String token) async => active;
  @override
  Future<Map<String, dynamic>?> getTripStatus(String t, String id) async =>
      status;
  @override
  Future<Map<String, dynamic>?> getTripDetails(String t, String id) async =>
      details;
  @override
  noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Channel implements WebSocketChannel {
  _Channel() : _in = StreamController<dynamic>();
  final StreamController<dynamic> _in;
  final sent = <dynamic>[];
  final _ready = Completer<void>();
  void open() => _ready.complete();

  @override
  Future<void> get ready => _ready.future;
  @override
  Stream<dynamic> get stream => _in.stream;
  @override
  WebSocketSink get sink => _Sink(sent);
  @override
  int? get closeCode => null;
  @override
  String? get closeReason => null;
  @override
  String? get protocol => null;
  @override
  noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Sink implements WebSocketSink {
  _Sink(this.sent);
  final List<dynamic> sent;
  @override
  void add(dynamic data) => sent.add(data);
  @override
  Future<void> close([int? closeCode, String? closeReason]) async {}
  @override
  noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Widget _row(List<String> labels, double width, {double textScale = 1.0}) =>
    MaterialApp(
      theme: sgTheme(SgPalette.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: SgSizeScope(child: child!),
      ),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            child: Row(
              children: [
                for (final l in labels)
                  Expanded(
                    child: SgIconButtonWide(
                      icon: SgIcons.message,
                      label: l,
                      onTap: () {},
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

void main() {
  setUp(() => SgAppearance.instance.apply());

  group('action labels never break mid-word', () {
    for (final entry in {
      'en': ['Share', 'Call', 'Message', 'Safety'],
      'te': ['షేర్', 'కాల్', 'సందేశం', 'భద్రత'],
    }.entries) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('${entry.key} at 360dp, text x$scale', (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 3.0;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(_row(entry.value, 336, textScale: scale));
          expect(tester.takeException(), isNull);
          for (final l in entry.value) {
            final p = tester.renderObject<RenderParagraph>(find.text(l));
            // One line: the whole word stays together (it shrinks to fit).
            expect(p.size.height, lessThan(16 * 1.6 * scale * 1.5), reason: l);
            expect(p.didExceedMaxLines, isFalse, reason: l);
          }
        });
      }
    }
  });

  group('rating after a restore', () {
    late _Ride svc;
    late ProviderContainer c;
    setUp(() async {
      SharedPreferences.setMockInitialValues({'access_token': 't'});
      svc = _Ride();
      c = ProviderContainer(
        overrides: [rideServiceProvider.overrideWithValue(svc)],
      );
    });
    tearDown(() => c.dispose());

    test('is fetched from the trip details when /active/ lacks it', () async {
      svc.active = {
        'status': 'success',
        'data': {'id': 5, 'status': 'in_progress', 'driver_name': 'Ravi'},
      };
      svc.details = {
        'status': 'success',
        'data': {'id': 5, 'driver_rating': '4.86'},
      };
      await c.read(rideNotifierProvider.notifier).loadInitialState();
      expect(
        c.read(rideNotifierProvider).rawResponse?['driver_rating'],
        '4.86',
      );
    });
  });

  group('a search the server ended', () {
    late _Ride svc;
    late ProviderContainer c;
    setUp(() async {
      SharedPreferences.setMockInitialValues({'access_token': 't'});
      svc = _Ride();
      c = ProviderContainer(
        overrides: [rideServiceProvider.overrideWithValue(svc)],
      );
    });
    tearDown(() => c.dispose());

    test('the push while searching shows the no-driver notice', () async {
      final n = c.read(rideNotifierProvider.notifier);
      n.setSearching(vehicleType: 'sedan');
      n.updateFromWebSocket({'type': 'trip_created', 'trip_id': 143});
      await n.updateFromNotification({
        'type': 'ride_cancelled',
        'trip_id': '143',
      });
      await Future<void>.delayed(Duration.zero);
      final s = c.read(rideNotifierProvider);
      expect(s.status, RideStatus.searchingDriver);
      expect(s.searchFailure, kNoDriverMessage);
    });

    test('resume does not wipe the notice (no trip on the server)', () async {
      final n = c.read(rideNotifierProvider.notifier);
      n.setSearching(vehicleType: 'sedan');
      n.updateFromWebSocket({
        'type': 'trip_update',
        'trip_id': 143,
        'status': 'cancel',
        'reason': 'no_driver_accepted',
        'cancelled_by': 'system',
      });
      expect(c.read(rideNotifierProvider).searchFailure, isNotNull);
      svc.active = null;
      await n.loadInitialState(); // what the app does on resume
      expect(c.read(rideNotifierProvider).searchFailure, isNotNull);
      expect(c.read(rideNotifierProvider).status, RideStatus.searchingDriver);
    });

    test('a refetch that finds the trip cancelled says so', () async {
      final n = c.read(rideNotifierProvider.notifier);
      n.setSearching(vehicleType: 'sedan');
      n.updateFromWebSocket({'type': 'trip_created', 'trip_id': 143});
      svc.active = {
        'status': 'success',
        'data': {'id': 143, 'status': 'cancelled'},
      };
      await n.loadInitialState();
      expect(c.read(rideNotifierProvider).searchFailure, kNoDriverMessage);
    });
  });

  group('a restored search and an expired quote', () {
    test('the restored search knows its vehicle class', () async {
      SharedPreferences.setMockInitialValues({'access_token': 't'});
      final svc = _Ride()
        ..active = {
          'status': 'success',
          'data': {
            'id': 9,
            'status': 'requested',
            'requested_vehicle_type': 'sedan',
          },
        };
      final c = ProviderContainer(
        overrides: [rideServiceProvider.overrideWithValue(svc)],
      );
      addTearDown(c.dispose);
      await c.read(rideNotifierProvider.notifier).loadInitialState();
      final s = c.read(rideNotifierProvider);
      expect(s.status, RideStatus.searchingDriver);
      expect(s.vehicleType, 'sedan');
    });

    testWidgets('QUOTE_EXPIRED keeps the rider off Home', (tester) async {
      SharedPreferences.setMockInitialValues({'access_token': 't'});
      final router = GoRouter(
        initialLocation: '/searching-driver',
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const Text('home')),
          GoRoute(
            path: '/searching-driver',
            builder: (_, _) => const Text('search'),
          ),
        ],
      );
      addTearDown(router.dispose);
      final c = ProviderContainer(
        overrides: [rideServiceProvider.overrideWithValue(_Ride())],
      );
      addTearDown(c.dispose);
      addTearDown(QuoteLockState.instance.clear);
      final n = c.read(rideNotifierProvider.notifier);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: RideNavigationHandler(
            router: router,
            child: MaterialApp.router(routerConfig: router),
          ),
        ),
      );
      n.setSearching(vehicleType: 'sedan');
      await tester.pumpAndSettle();
      router.go('/searching-driver');
      await tester.pumpAndSettle();
      expect(find.text('search'), findsOneWidget);
      n.updateFromWebSocket({
        'type': 'error',
        'code': 'QUOTE_EXPIRED',
        'reason': 'expired',
        'message': 'The fare changed because time passed.',
        'fresh_quote': {'estimated_fare': '260.00', 'vehicle_type': 'sedan'},
      });
      await tester.pumpAndSettle();
      expect(QuoteLockState.instance.pending, isNotNull);
      expect(c.read(rideNotifierProvider).status, RideStatus.none);
      expect(find.text('home'), findsNothing);
    });
  });

  group('the booking payload goes out once', () {
    test('two overlapping connects send the request exactly once', () async {
      final channels = <_Channel>[];
      final svc = WebSocketService(
        uriResolver: (url) async {
          // The ticket answer takes a moment, as on a real network.
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return Uri.parse('ws://test/ride');
        },
        channelFactory: (uri) {
          final ch = _Channel();
          channels.add(ch);
          scheduleMicrotask(ch.open);
          return ch;
        },
      );
      void book() => svc.requestRide(
        token: 't',
        pickupLat: 17.4,
        pickupLng: 78.4,
        destinationLat: 17.5,
        destinationLng: 78.5,
        distanceKm: 5,
        durationMin: 10,
        vehicleType: 'sedan',
        pickupAddress: 'a',
        destinationAddress: 'b',
        paymentMethod: 'cash',
      );
      book();
      book(); // the search screen can start twice
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final total = channels.fold<int>(0, (n, c) => n + c.sent.length);
      expect(channels, hasLength(1));
      expect(total, 1);
      svc.abandonRideRequest();
    });
  });
}
