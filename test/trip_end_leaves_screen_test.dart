/// The rider must leave the trip screen when the trip ends (QA, 10 Dec: the
/// driver completed the trip and the rider stayed on "in trip" until the app
/// was force-stopped).
///
/// Cause: the trip screen only left on the last socket frame's own `status`
/// (`complete` / `cancel`). A trip that ended while the socket was down is
/// learned from the trip greeting, a push or the resume refetch, which move
/// the ride state but never that frame. The screen now follows the ride state,
/// and the greeting and the resume refetch both carry a completion.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saaradhigo_rider/navigation/ride_navigation_handler.dart';
import 'package:saaradhigo_rider/screens/home/rider_flow_screens.dart'
    show TrackingExit, trackingExitFor;
import 'package:saaradhigo_rider/services/ride_service.dart';
import 'package:saaradhigo_rider/state/lifecycle_observer.dart';
import 'package:saaradhigo_rider/state/ride_notifier.dart';
import 'package:saaradhigo_rider/state/ride_state.dart';

class _Service implements RideService {
  Map<String, dynamic>? active;

  @override
  Future<Map<String, dynamic>?> fetchActiveTrip(String token) async => active;

  @override
  Future<Map<String, dynamic>?> getTripStatus(String token, String id) async =>
      active;

  @override
  Future<Map<String, dynamic>?> getTripDetails(String token, String id) async =>
      {'status': 'success', 'data': {}};

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _frame(String status) => {
  'type': 'trip_status_update',
  'trip_id': 143,
  'status': status,
};

void main() {
  group('trackingExitFor', () {
    test('a trip still on stays', () {
      for (final s in [
        RideStatus.driverAccepted,
        RideStatus.driverArrived,
        RideStatus.rideStarted,
      ]) {
        expect(trackingExitFor(s, sawActiveRide: true), isNull);
      }
    });

    test('completed (and paid or awaiting payment) goes to the receipt', () {
      for (final s in [
        RideStatus.rideCompleted,
        RideStatus.paymentPending,
        RideStatus.rated,
      ]) {
        expect(trackingExitFor(s, sawActiveRide: true), TrackingExit.receipt);
      }
    });

    test('cancelled goes home, and so does a ride cleared after it was on', () {
      expect(
        trackingExitFor(RideStatus.cancelled, sawActiveRide: false),
        TrackingExit.home,
      );
      expect(
        trackingExitFor(RideStatus.none, sawActiveRide: true),
        TrackingExit.home,
      );
      expect(trackingExitFor(RideStatus.none, sawActiveRide: false), isNull);
    });
  });

  group('ride state and navigation', () {
    late _Service service;
    late ProviderContainer container;
    late GoRouter router;
    late RideNotifier notifier;

    Future<void> pump(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'access_token': 't'});
      service = _Service();
      router = GoRouter(
        initialLocation: '/tracking',
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const Text('home')),
          GoRoute(path: '/tracking', builder: (_, _) => const Text('trip')),
          GoRoute(
            path: '/ride-summary',
            builder: (_, _) => const Text('receipt'),
          ),
        ],
      );
      addTearDown(router.dispose);
      container = ProviderContainer(
        overrides: [rideServiceProvider.overrideWithValue(service)],
      );
      addTearDown(container.dispose);
      notifier = container.read(rideNotifierProvider.notifier);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RideNavigationHandler(
            router: router,
            child: LifecycleObserver(
              child: MaterialApp.router(routerConfig: router),
            ),
          ),
        ),
      );
      notifier.setSearching(vehicleType: 'sedan');
      notifier.updateFromWebSocket({..._frame('accept'), 'otp': '1234'});
      notifier.updateFromWebSocket(_frame('start'));
      await tester.pumpAndSettle();
      // The rider is on the trip screen.
      router.go('/tracking');
      await tester.pumpAndSettle();
    }

    testWidgets('the completed event leaves for the receipt', (tester) async {
      await pump(tester);
      expect(
        container.read(rideNotifierProvider).status,
        RideStatus.rideStarted,
      );
      notifier.updateFromWebSocket(_frame('complete'));
      await tester.pumpAndSettle();
      expect(
        container.read(rideNotifierProvider).status,
        RideStatus.rideCompleted,
      );
      expect(find.text('receipt'), findsOneWidget);
    });

    testWidgets('a `completed` status code works the same', (tester) async {
      await pump(tester);
      notifier.updateFromWebSocket(_frame('completed'));
      await tester.pumpAndSettle();
      expect(find.text('receipt'), findsOneWidget);
    });

    testWidgets('the cancelled event leaves the trip', (tester) async {
      await pump(tester);
      notifier.updateFromWebSocket(_frame('cancel'));
      await tester.pumpAndSettle();
      expect(container.read(rideNotifierProvider).status, RideStatus.cancelled);
      expect(find.text('trip'), findsNothing);
    });

    testWidgets('the socket greeting after a reconnect ends a completed trip', (
      tester,
    ) async {
      await pump(tester);
      // The completion was sent while the socket was down; the next connect
      // says so in its greeting.
      notifier.updateFromWebSocket({
        'type': 'connection_established',
        'trip_id': '143',
        'trip_status': 'completed',
      });
      await tester.pumpAndSettle();
      expect(find.text('receipt'), findsOneWidget);
    });

    testWidgets('resuming the app refetches the trip and leaves it when it '
        'has ended', (tester) async {
      await pump(tester);
      expect(find.text('trip'), findsOneWidget);

      // Ended (and paid) while the app was in the background; no frame was seen.
      service.active = {
        'status': 'success',
        'data': {
          'id': 143,
          'status': 'completed',
          'payment_status': 'completed',
          'is_active': false,
          'recovery': 'recently_completed',
        },
      };
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();

      expect(
        container.read(rideNotifierProvider).status,
        RideStatus.rideCompleted,
      );
      expect(find.text('receipt'), findsOneWidget);
    });
  });
}
