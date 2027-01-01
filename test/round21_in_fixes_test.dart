// The rider failures of the round 21 India phone run (1 Jan 2027).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:saaradhigo_rider/core/trip_eta.dart';
import 'package:saaradhigo_rider/providers/map_provider.dart';
import 'package:saaradhigo_rider/providers/notification_provider.dart';
import 'package:saaradhigo_rider/services/fare_service.dart';
import 'package:saaradhigo_rider/services/location_service.dart';
import 'package:saaradhigo_rider/services/models/location_model.dart';
import 'package:saaradhigo_rider/services/models/notification_model.dart';
import 'package:saaradhigo_rider/services/notification_service.dart';
import 'package:saaradhigo_rider/services/session_events.dart';
import 'package:saaradhigo_rider/ui/cancel_confirm.dart';
import 'package:saaradhigo_rider/ui/trip_t2_widgets.dart';
import 'package:saaradhigo_rider/widgets/fare_breakdown.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/screen_test_harness.dart';

const _fee = CancelCost(free: false, fee: '11.00', currency: 'INR');

Future<void> _open(
  WidgetTester t,
  CancelCost cost,
  String reason, {
  bool reached = false,
}) async {
  await t.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => confirmCancelTrip(
            context,
            cost,
            reason: reason,
            reachedPickup: reached,
          ),
          child: const Text('go'),
        ),
      ),
    ),
  );
  await t.tap(find.text('go'));
  await t.pumpAndSettle();
}

class _Location extends LocationService {
  int details = 0;

  @override
  Future<PlaceDetails?> getPlaceDetails(String id, String session) async =>
      ++details == 1
      ? null
      : PlaceDetails(
          placeId: id,
          name: 'Mindspace',
          formattedAddress: '',
          latitude: 17.44,
          longitude: 78.38,
        );

  @override
  Future<Map<String, dynamic>?> getDirections({
    required LatLng origin,
    required LatLng destination,
  }) async => null;
}

class _Notifications extends NotificationService {
  @override
  Future<Map<String, dynamic>> fetchNotifications(
    String token, {
    int page = 1,
  }) async => {
    'notifications': [
      NotificationModel.fromJson({
        'id': 1,
        'is_read': false,
        'created_at': '2027-01-01T10:00:00Z',
      }),
    ],
    'hasNext': false,
    'statusCode': 200,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    stubStartupPluginChannels();
    SharedPreferences.setMockInitialValues({'access_token': 'a'});
  });

  testWidgets('no-show before the pickup is free on an older server', (
    t,
  ) async {
    await _open(t, _fee, 'no_show');
    expect(find.text('Cancelling now is free.'), findsOneWidget);
  });

  testWidgets('no-show after the driver reached shows the fee', (t) async {
    await _open(t, _fee, 'no_show', reached: true);
    expect(find.textContaining('fee of ₹11'), findsOneWidget);
  });

  test('free_reasons from the server wins over the local rule', () {
    const cost = CancelCost(free: false, fee: '11', freeReasons: ['safety']);
    expect(cost.freeFor('safety', reachedPickup: true), isTrue);
    expect(cost.freeFor('no_show', reachedPickup: false), isFalse);
    expect(_fee.freeFor('safety', reachedPickup: true), isTrue);
    expect(_fee.freeFor('changed_plans', reachedPickup: false), isFalse);
  });

  testWidgets('the breakdown says a fee from an earlier trip is added', (
    t,
  ) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FareBreakdown(
              fareData: {
                'estimated_fare': '110',
                'currency': 'INR',
                'cancellation_due': {'amount': '11.00', 'currency': 'INR'},
              },
            ),
          ),
        ),
      ),
    );
    expect(
      find.text('Plus ₹11 cancellation fee from an earlier trip'),
      findsOneWidget,
    );
    expect(cancellationDueLine({'cancellation_due': null}), isNull);
  });

  test('Retry asks again for a drop whose details failed', () async {
    final location = _Location();
    final map = MapProvider(locationService: location, fareService: _Fares());
    await map.prepareAndCalculateRoute(
      presetPickup: const LatLng(17.46, 78.36),
      pickupName: 'Depot',
      dropPlaceId: 'x',
    );
    expect(map.dropLocation, isNull);
    await map.retryFares();
    expect(location.details, 2);
    expect(map.dropLocation?.name, 'Mindspace');
  });

  test('an unreasonable ETA is not shown', () {
    final now = DateTime(2027, 1, 1, 2);
    expect(
      ArrivalEstimate.from(startedAt: now, estimatedMinutes: 32248, now: now),
      isNull,
    );
    final eta = TripEta.fromJson({
      'phase': 'to_drop',
      'drop_eta_min': 32248,
      'pickup_eta_min': -3,
      'arrive_at': '2027-01-01T02:26:00+05:30',
    })!;
    expect(eta.dropEtaMin, isNull);
    expect(eta.pickupEtaMin, isNull);
    expect(eta.arrivalClock, isNull);
  });

  test('sign-out clears the unread badge', () async {
    final provider = NotificationProvider(
      notificationService: _Notifications(),
    );
    await provider.fetchNotifications();
    expect(provider.unreadCount, 1);
    SessionEvents.emitSignedOut();
    expect(provider.unreadCount, 0);
    expect(provider.notifications, isEmpty);
    provider.dispose();
  });
}

class _Fares extends FareService {
  @override
  Future<List<String>?> vehicleTypesAt(double lat, double lng) async => [];
}
