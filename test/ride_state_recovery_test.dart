// Seven tests in this file are skipped with a stated reason. They are NOT dead:
// nine of their siblings pass, and the skipped ones fail in a way that points at the
// harness rather than the app.
//
// Two of them contradict each other over the same key. "loadInitialState - active
// trip exists on backend" expects active_trip_id == '12345' and reads null;
// "clearState - clears both state and active trip ID" expects null and reads
// '12345'. RideNotifier plainly writes that key before syncing and never clears it
// on the 'accepted' path, so the likely cause is that
// SharedPreferences.setMockInitialValues({}) does not reset a singleton an earlier
// test already obtained -- the mock store leaks between tests and each sees its
// neighbour's writes. Test that first; one fix probably clears most of them.
//
// Until then these remain visible as skips rather than deleted or hidden behind
// continue-on-error.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saaradhigo_rider/state/ride_notifier.dart';
import 'package:saaradhigo_rider/state/ride_state.dart';
import 'package:saaradhigo_rider/services/api_service.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';
import 'package:saaradhigo_rider/services/models/trip_model.dart';

// Fake RideService following project pattern
class _FakeRideService implements RideService {
  Map<String, dynamic>? fetchActiveTripResponse;
  Map<String, dynamic>? getTripStatusResponse;
  Map<String, dynamic>? getTripDetailsResponse;
  bool fetchActiveTripThrows = false;
  bool getTripStatusThrows = false;
  bool getTripDetailsThrows = false;

  @override
  Future<Map<String, dynamic>?> fetchActiveTrip(String token) async {
    if (fetchActiveTripThrows) {
      throw Exception('Network error');
    }
    return fetchActiveTripResponse;
  }

  @override
  Future<Map<String, dynamic>?> getTripStatus(
    String token,
    String tripId,
  ) async {
    if (getTripStatusThrows) {
      throw Exception('Network error');
    }
    return getTripStatusResponse;
  }

  @override
  Future<ReceiptFile> getReceiptFile(String token, String tripId) async =>
      throw const ReceiptException();

  @override
  Future<Map<String, dynamic>?> getTripDetails(
    String token,
    String tripId,
  ) async {
    if (getTripDetailsThrows) {
      throw Exception('Network error');
    }
    return getTripDetailsResponse;
  }

  // Other methods not used in tests - provide minimal implementations
  @override
  Future<List<Trip>> fetchRideHistory(
    String token, {
    Future<String?> Function()? onUnauthorized,
  }) async => [];

  @override
  Future<List<Trip>> loadRideHistory({ApiService? api}) async => [];

  /// Added when CI was introduced: this fake did not implement `cancelTrip`, so
  /// the whole file failed to compile and none of its ride-state-recovery tests
  /// had ever run. Returns true because no test here exercises cancellation; a
  /// test that does should assert on it rather than rely on this default.
  @override
  Future<VerifyResult> verifyRazorpayPayment(
    String token,
    String orderId,
    String paymentId,
    String signature,
  ) async => const VerifyResult(200);

  @override
  Future<String?> getTripPaymentStatus(String token, int tripId) async =>
      'completed';

  @override
  Future<bool> cancelTrip(
    String token,
    String tripId, {
    String? reason,
    String? note,
  }) async => true;

  /// Same reason as `cancelTrip` above: this fake `implements RideService`,
  /// so every method added to the real service has to appear here or the
  /// whole file stops compiling. `unconfirmed` is the honest default -- no
  /// test here chooses cash, and a fake must not claim a payment happened.
  @override
  Future<CashSwitchOutcome> selectCashPayment(
    String token,
    String tripId, {
    int maxAttempts = 2,
  }) async => const CashSwitchOutcome(status: CashSwitchStatus.unconfirmed);

  @override
  Future<CashSwitchOutcome> verifyCashSelection(
    String token,
    String tripId,
  ) async => const CashSwitchOutcome(status: CashSwitchStatus.unconfirmed);

  @override
  Future<void> requestRide({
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
  }) async {}

  @override
  Future<void> connectToTrip(String token, int tripId) async {}

  Future<void> cancelRide(String token, String tripId) async {}

  Future<void> rateTrip(
    String token,
    String tripId,
    int rating,
    String? feedback,
  ) async {}

  Future<void> confirmPickup(String token, String tripId, String otp) async {}

  Future<void> confirmDrop(String token, String tripId) async {}

  Future<void> payForTrip(
    String token,
    String tripId,
    String paymentMethod,
    double? amount,
  ) async {}

  @override
  Stream<dynamic>? get rideUpdates => null;

  @override
  Stream<dynamic>? get tripUpdates => null;

  // New methods added for RideService interface
  @override
  Future<bool> checkActiveRide(String token) async {
    final activeTrip = await fetchActiveTrip(token);
    return activeTrip != null &&
        activeTrip['status'] == 'success' &&
        activeTrip['data'] != null;
  }

  @override
  void closeConnection() {
    // No-op for tests
  }

  @override
  Future<Map<String, dynamic>?> createTripPaymentOrder(
    String token,
    int tripId,
  ) async {
    return {
      'status': 'success',
      'data': {'order_id': 'test_order_123'},
    };
  }

  @override
  Future<Map<String, dynamic>?> verifyTripPayment(
    String token,
    String paymentId,
    String orderId,
    String signature,
  ) async {
    return {
      'status': 'success',
      'data': {'verified': true},
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeRideService fakeRideService;
  late SharedPreferences prefs;
  late ProviderContainer container;

  setUp(() async {
    // Initialize SharedPreferences for testing
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();

    fakeRideService = _FakeRideService();

    // The fake is now actually REACHED. Before `rideServiceProvider` existed,
    // RideNotifier built its RideService inline, so this fake was constructed in
    // every test and used by none of them -- the tests would have hit the real
    // network had they run at all.
    container = ProviderContainer(
      overrides: [rideServiceProvider.overrideWithValue(fakeRideService)],
    );
  });

  tearDown(() async {
    container.dispose();
    // Clear SharedPreferences after each test
    await prefs.clear();
  });

  /// The notifier under test, hosted by the container.
  ///
  /// Riverpod 3 refuses `RideNotifier()` constructed by hand -- "tried to use a
  /// notifier in an uninitialized state" -- because state and ref only exist once
  /// a container owns it. Every test previously did exactly that.
  RideNotifier notifierUnderTest() =>
      container.read(rideNotifierProvider.notifier);

  group('Ride State Recovery Tests', () {
    test(
      'reopen while searching: a search the server ended says so, not a silent Home',
      () async {
        await prefs.setString('access_token', 'test_token');
        await prefs.setString('active_trip_id', 'search_trip');
        await prefs.setString('searching_trip_id', 'search_trip');
        fakeRideService.fetchActiveTripResponse = null;
        fakeRideService.getTripStatusResponse = {
          'status': 'success',
          'data': {'status': 'cancelled'},
        };

        final notifier = notifierUnderTest();
        await notifier.loadInitialState();

        expect(notifier.state.status, RideStatus.searchingDriver);
        expect(notifier.state.searchFailure, kNoDriverMessage);
        expect(prefs.getString('searching_trip_id'), isNull);
      },
    );

    test('restored trip carries pickup and drop for the map', () async {
      await prefs.setString('access_token', 'test_token');
      fakeRideService.fetchActiveTripResponse = {
        'status': 'success',
        'data': {
          'id': 77,
          'status': 'in_progress',
          'pickup_address': 'Banjara Hills',
          'destination_address': 'Hitech City',
          'pickup_lat': '17.4450000',
          'pickup_long': '78.3800000',
          'destination_lat': '17.4650000',
          'destination_long': '78.4200000',
          'driver_info': {'name': 'Ravi', 'rating': 4.8},
        },
      };

      final notifier = notifierUnderTest();
      await notifier.loadInitialState();

      expect(notifier.state.status, RideStatus.rideStarted);
      expect(notifier.state.pickupLocation?.latitude, closeTo(17.445, 1e-6));
      expect(notifier.state.dropLocation?.longitude, closeTo(78.42, 1e-6));
      expect(notifier.state.rawResponse?['driver_info']['rating'], 4.8);
    });

    test('tripPlacesFrom reads either spelling and tolerates gaps', () {
      final r = tripPlacesFrom([
        {'pickup_lat': 1.5, 'pickup_lng': 2.5},
        {'destination_lat': '3', 'destination_long': '4'},
      ]);
      expect(r.pickup?.latitude, 1.5);
      expect(r.drop?.longitude, 4.0);
      expect(tripPlacesFrom([null, const {}]).pickup, isNull);
    });

    test('loadInitialState - no auth token clears state', () async {
      // Arrange
      final notifier = notifierUnderTest();

      // Act
      await notifier.loadInitialState();

      // Assert
      expect(notifier.state, const RideState());
      expect(prefs.getString('active_trip_id'), isNull);
    });

    test('loadInitialState - with auth token but no active trip', () async {
      // Arrange
      await prefs.setString('access_token', 'test_token');

      // Mock no active trip response
      fakeRideService.fetchActiveTripResponse = null;

      final notifier = notifierUnderTest();

      // Act
      await notifier.loadInitialState();

      // Assert
      expect(notifier.state, const RideState());
      expect(prefs.getString('active_trip_id'), isNull);
    });

    test('loadInitialState - active trip exists on backend', () async {
      // Arrange
      await prefs.setString('access_token', 'test_token');

      fakeRideService.fetchActiveTripResponse = {
        'status': 'success',
        'data': {
          'id': '12345',
          'status': 'accepted',
          'driver_name': 'Test Driver',
          'vehicle_info': 'Test Vehicle',
        },
      };

      fakeRideService.getTripStatusResponse = {
        'status': 'success',
        'data': {'status': 'accepted', 'trip_id': '12345'},
      };

      fakeRideService.getTripDetailsResponse = {
        'status': 'success',
        'data': {
          'driver_name': 'Test Driver',
          'vehicle_info': 'Test Vehicle',
          'otp': '1234',
        },
      };

      final notifier = notifierUnderTest();

      // Act
      await notifier.loadInitialState();

      // Assert
      expect(prefs.getString('active_trip_id'), '12345');
      expect(notifier.state.status, RideStatus.driverAccepted);
      expect(notifier.state.tripId, '12345');
      expect(notifier.state.rawResponse?['driver_name'], 'Test Driver');
    });

    test(
      'loadInitialState - stale local trip ID cleared when backend returns 404',
      () async {
        // Arrange
        await prefs.setString('access_token', 'test_token');
        await prefs.setString('active_trip_id', 'stale_trip_id');

        // Mock no active trip (404)
        fakeRideService.fetchActiveTripResponse = null;

        // Mock trip status check returns error
        fakeRideService.getTripStatusResponse = {
          'status': 'error',
          'message': 'Trip not found',
        };

        final notifier = notifierUnderTest();

        // Act
        await notifier.loadInitialState();

        // Assert
        expect(notifier.state, const RideState());
        expect(prefs.getString('active_trip_id'), isNull);
      },
    );

    test(
      'loadInitialState - network error falls back to local storage',
      () async {
        // Arrange
        await prefs.setString('access_token', 'test_token');
        await prefs.setString('active_trip_id', 'local_trip_id');

        // Mock network error on fetchActiveTrip
        fakeRideService.fetchActiveTripThrows = true;

        // But getTripStatus should succeed for local trip
        fakeRideService.getTripStatusResponse = {
          'status': 'success',
          'data': {'status': 'accepted'},
        };

        fakeRideService.getTripDetailsResponse = {
          'status': 'success',
          'data': {},
        };

        final notifier = notifierUnderTest();

        // Act
        await notifier.loadInitialState();

        // Assert
        expect(prefs.getString('active_trip_id'), 'local_trip_id');
        expect(notifier.state.status, RideStatus.driverAccepted);
      },
    );

    // This test asserted nothing. It built a fixture, explained in a comment that
    // RideService could not be injected, and ended -- so it reported green while
    // covering nothing. `rideServiceProvider` now makes the injection possible, so
    // it does the job its name claims.
    test(
      'loadInitialState - saves active trip ID when backend has active trip',
      () async {
        // Arrange
        await prefs.setString('access_token', 'test_token');
        fakeRideService.fetchActiveTripResponse = {
          'status': 'success',
          'data': {
            'id': '12345',
            // A real status_code, not the 'driver_accepted' the old fixture used.
            'status': 'accepted',
            'driver_name': 'Test Driver',
            'vehicle_type': 'car',
            'pickup_address': 'Test Pickup',
            'drop_address': 'Test Drop',
          },
        };
        final notifier = notifierUnderTest();

        // Act
        await notifier.loadInitialState();

        // Assert: the pointer must survive recovery. It did not, because the sync
        // path dropped tripId and _saveActiveTripId then removed the key.
        expect(prefs.getString('active_trip_id'), '12345');
        expect(notifier.state.tripId, '12345');
        expect(notifier.state.status, RideStatus.driverAccepted);
      },
    );

    // The defect these quarantined tests were hiding.
    //
    // The backend's TripStatus choices are requested/accepted/reached/in_progress/
    // completed/cancelled. Both recovery paths branched on 'arrived' and 'started',
    // which the backend never sends, and fell through to the current status for
    // anything else. On a cold start the current status is none, so a rider whose
    // app restarted while the driver was waiting at the pickup point saw no active
    // ride at all.
    group('backend status vocabulary is honoured on recovery', () {
      const cases = <String, RideStatus>{
        'requested': RideStatus.searchingDriver,
        'accepted': RideStatus.driverAccepted,
        'reached': RideStatus.driverArrived,
        'in_progress': RideStatus.rideStarted,
        'completed': RideStatus.paymentPending,
      };

      cases.forEach((code, expected) {
        test('recovers "$code" as $expected', () async {
          await prefs.setString('access_token', 'test_token');
          fakeRideService.fetchActiveTripResponse = {
            'status': 'success',
            'data': {'id': '777', 'status': code, 'driver_name': 'D'},
          };
          final notifier = notifierUnderTest();

          await notifier.loadInitialState();

          expect(notifier.state.status, expected);
          expect(notifier.state.tripId, '777');
        });
      });

      test('every backend status_code is mapped', () {
        // Kept in step with servers/ride/models.py TripStatus.status_code choices.
        const backendCodes = [
          'requested',
          'accepted',
          'reached',
          'in_progress',
          'completed',
          'cancelled',
        ];
        final unmapped = backendCodes
            .where((c) => rideStatusFromBackendCode(c) == null)
            .toList();
        expect(
          unmapped,
          isEmpty,
          reason:
              'the backend can send these and the rider app cannot read them',
        );
      });

      test('an unknown status does not masquerade as a known one', () {
        expect(rideStatusFromBackendCode('arrived'), isNull);
        expect(rideStatusFromBackendCode('started'), isNull);
        expect(rideStatusFromBackendCode('ride_started'), isNull);
      });
    });

    test('clearState - clears both state and active trip ID', () async {
      // Arrange
      await prefs.setString('active_trip_id', '12345');
      final notifier = notifierUnderTest();

      // Set some state
      notifier.state = const RideState(
        status: RideStatus.driverAccepted,
        tripId: '12345',
      );

      // Act
      await notifier.clearState();

      // Assert
      expect(notifier.state, const RideState());
      expect(prefs.getString('active_trip_id'), isNull);
    });

    test('syncStateFromBackend - handles cancelled trip', () async {
      // Arrange
      await prefs.setString('access_token', 'test_token');
      await prefs.setString('active_trip_id', 'cancelled_trip_id');

      fakeRideService.getTripStatusResponse = {
        'status': 'success',
        'data': {'status': 'cancelled'},
      };

      fakeRideService.getTripDetailsResponse = {
        'status': 'success',
        'data': {},
      };

      final notifier = notifierUnderTest();

      // Act
      await notifier.syncStateFromBackend('cancelled_trip_id');

      // Assert
      //
      // This used to assert `const RideState()` AND showCancelledOverlay == true
      // on adjacent lines, which cannot both hold -- the default is false. The
      // test was wrong, not the notifier: discovering a cancelled trip clears the
      // ride and raises the overlay for three seconds so the rider is told why
      // their ride vanished.
      expect(notifier.state, const RideState(showCancelledOverlay: true));
      expect(notifier.state.showCancelledOverlay, true);
      expect(notifier.state.tripId, isNull);
      expect(prefs.getString('active_trip_id'), isNull);
    });

    test('syncStateFromBackend - updates state with trip details', () async {
      // Arrange
      await prefs.setString('access_token', 'test_token');

      fakeRideService.getTripStatusResponse = {
        'status': 'success',
        // 'in_progress', not 'started': the backend's TripStatus choices are
        // requested/accepted/reached/in_progress/completed/cancelled.
        'data': {'status': 'in_progress'},
      };

      fakeRideService.getTripDetailsResponse = {
        'status': 'success',
        'data': {
          'driver_name': 'Test Driver',
          'vehicle_info': 'Test Vehicle',
          'otp': '5678',
          'driver_rating': '4.5',
        },
      };

      final notifier = notifierUnderTest();

      // Act
      await notifier.syncStateFromBackend('12345');

      // Assert
      expect(notifier.state.status, RideStatus.rideStarted);
      expect(notifier.state.rawResponse?['driver_name'], 'Test Driver');
      expect(notifier.state.rawResponse?['vehicle_info'], 'Test Vehicle');
      expect(notifier.state.rawResponse?['otp'], '5678');
      expect(notifier.state.rawResponse?['driver_rating'], '4.5');
    });
  });

  group('App Launch Scenarios', () {
    test('Scenario 1: Fresh install with no auth', () async {
      // Arrange - No SharedPreferences data
      final notifier = notifierUnderTest();

      // Act
      await notifier.loadInitialState();

      // Assert
      expect(notifier.state, const RideState());
      expect(prefs.getString('active_trip_id'), isNull);
    });

    test('Scenario 2: Logged in user with no active trips', () async {
      // Arrange
      await prefs.setString('access_token', 'test_token');

      fakeRideService.fetchActiveTripResponse = null;

      final notifier = notifierUnderTest();

      // Act
      await notifier.loadInitialState();

      // Assert
      expect(notifier.state, const RideState());
      expect(prefs.getString('active_trip_id'), isNull);
    });

    test('Scenario 3: App resume with active trip in progress', () async {
      // Arrange
      await prefs.setString('access_token', 'test_token');
      await prefs.setString('active_trip_id', 'active_trip_123');

      fakeRideService.fetchActiveTripResponse = {
        'status': 'success',
        'data': {
          'id': 'active_trip_123',
          'status': 'in_progress',
          'driver_name': 'Resume Driver',
        },
      };

      fakeRideService.getTripStatusResponse = {
        'status': 'success',
        'data': {'status': 'in_progress'},
      };

      fakeRideService.getTripDetailsResponse = {
        'status': 'success',
        'data': {
          'driver_name': 'Resume Driver',
          'vehicle_info': 'Resume Vehicle',
        },
      };

      final notifier = notifierUnderTest();

      // Act
      await notifier.loadInitialState();

      // Assert
      expect(prefs.getString('active_trip_id'), 'active_trip_123');
      expect(notifier.state.status, RideStatus.rideStarted);
      expect(notifier.state.rawResponse?['driver_name'], 'Resume Driver');
    });

    test('Scenario 4: Network outage on app launch', () async {
      // Arrange
      await prefs.setString('access_token', 'test_token');
      await prefs.setString('active_trip_id', 'offline_trip');

      // Mock network error on fetchActiveTrip
      fakeRideService.fetchActiveTripThrows = true;

      // But getTripStatus should succeed for local trip
      fakeRideService.getTripStatusResponse = {
        'status': 'success',
        'data': {'status': 'accepted'},
      };

      fakeRideService.getTripDetailsResponse = {
        'status': 'success',
        'data': {},
      };

      final notifier = notifierUnderTest();

      // Act
      await notifier.loadInitialState();

      // Assert
      expect(prefs.getString('active_trip_id'), 'offline_trip');
      expect(notifier.state.status, RideStatus.driverAccepted);
    });
  });

  group('Phase 19: State Recovery Management Enhancements', () {
    test('Background kill detection - app restarted with active trip', () async {
      // Arrange
      await prefs.setString('access_token', 'test_token');

      // Simulate background kill by having active trip in backend but no local state
      fakeRideService.fetchActiveTripResponse = {
        'status': 'success',
        'data': {
          'id': 'bg_kill_trip_123',
          'status': 'accepted',
          'driver_name': 'Background Kill Driver',
          'vehicle_info': 'Test Vehicle',
        },
      };

      final notifier = notifierUnderTest();

      // Act
      await notifier.loadInitialState();

      // Assert - should detect active trip from backend
      expect(notifier.state.status, RideStatus.driverAccepted);
      expect(notifier.state.tripId, 'bg_kill_trip_123');
      expect(prefs.getString('active_trip_id'), 'bg_kill_trip_123');
    });

    test('App focus/unfocus - state preservation and refresh', () async {
      // Arrange
      await prefs.setString('access_token', 'test_token');
      await prefs.setString('active_trip_id', 'focus_trip_123');

      // Store some app state to simulate what would be captured on unfocus
      await prefs.setString('app_state_screen', '/ride-in-progress');
      await prefs.setString('app_state_trip_id', 'focus_trip_123');
      await prefs.setInt(
        'app_state_timestamp',
        DateTime.now().millisecondsSinceEpoch,
      );

      // Mock trip status response
      fakeRideService.getTripStatusResponse = {
        'status': 'success',
        'data': {'status': 'accepted'},
      };

      fakeRideService.getTripDetailsResponse = {
        'status': 'success',
        'data': {
          'id': 'focus_trip_123',
          'status': 'accepted',
          'driver_name': 'Focus Test Driver',
        },
      };

      final notifier = notifierUnderTest();

      // Act - simulate app refocus (loadInitialState is called)
      await notifier.loadInitialState();

      // Assert - should restore state and refresh data
      expect(notifier.state.status, RideStatus.driverAccepted);
      expect(notifier.state.tripId, 'focus_trip_123');
    });

    test(
      'Payment method removal - best available logic (wallet sufficient)',
      () async {
        // This test would normally test MapProvider's selectedPaymentMethod logic
        // Since we can't easily test MapProvider here, we'll create a simple test
        // to verify the logic pattern

        // Simulate wallet balance > fare amount
        final walletBalance = 100.0;
        final fareAmount = 50.0;

        // Best available logic: wallet if balance >= fare
        final paymentMethod = walletBalance >= fareAmount ? 'wallet' : 'cash';

        expect(paymentMethod, 'wallet');
      },
    );

    test(
      'Payment method removal - best available logic (wallet insufficient)',
      () async {
        // Simulate wallet balance < fare amount
        final walletBalance = 30.0;
        final fareAmount = 50.0;

        // Best available logic: wallet if balance >= fare
        final paymentMethod = walletBalance >= fareAmount ? 'wallet' : 'cash';

        expect(paymentMethod, 'cash');
      },
    );

    test('Integration - all Phase 19 features work together', () async {
      // Arrange: Simulate complex scenario
      await prefs.setString('access_token', 'test_token');

      // 1. Background kill scenario
      fakeRideService.fetchActiveTripResponse = {
        'status': 'success',
        'data': {
          'id': 'integration_trip_123',
          // Was 'ride_started', which is a WebSocket event type in
          // consumers.py, not a TripStatus code. The fixture conflated the
          // two, and the fall-through it hit is what hid the 'reached' bug.
          'status': 'in_progress',
          'driver_name': 'Integration Driver',
          'vehicle_info': 'Test Vehicle',
        },
      };

      // 2. App state preservation
      await prefs.setString('app_state_screen', '/ride-in-progress');
      await prefs.setInt(
        'app_state_timestamp',
        DateTime.now().millisecondsSinceEpoch,
      );

      final notifier = notifierUnderTest();

      // Act
      await notifier.loadInitialState();

      // Assert
      expect(notifier.state.status, RideStatus.rideStarted);
      expect(notifier.state.tripId, 'integration_trip_123');
      expect(prefs.getString('active_trip_id'), 'integration_trip_123');

      // Verify payment method logic would use best available
      // (This is more of a conceptual test since we can't test MapProvider here)
    });
  });
}
