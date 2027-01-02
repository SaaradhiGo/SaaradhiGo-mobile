import 'dart:async';

import '../services/card_hold_service.dart';
import '../services/card_methods_service.dart';
import '../core/passenger.dart';
import '../core/recent_passengers.dart';
import '../utils/position.dart';
import '../core/vehicle_classes.dart';

import 'package:flutter/material.dart';

import '../utils/recent_places.dart';
import '../core/cancel_notice.dart';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

import '../services/location_service.dart';
import '../services/fare_service.dart';
import '../services/driver_service.dart';
import '../services/favorite_location_service.dart';
import '../services/ride_service.dart';
import '../services/session_events.dart';
import '../services/service_area_service.dart';
import '../services/models/location_model.dart';
import '../services/models/trip_model.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/ride_notifier.dart';
import '../state/ride_state.dart';
import '../services/websocket_service.dart';
import '../services/token_store.dart';
import '../core/promo/promo_selection.dart';
import '../core/pricing/quote_lock.dart';

enum LocationStatus { unknown, loading, confirmed, failed }

class MapProvider extends ChangeNotifier {
  final ProviderContainer? container;
  LocationStatus _locationStatus = LocationStatus.unknown;
  final LocationService _locationService;
  final FareService _fareService;
  final DriverService _driverService;
  final FavoriteLocationService _favoriteLocationService;
  final RideService _rideService;

  String _sessionToken = '';

  MapProvider({
    this.container,
    LocationService? locationService,
    FareService? fareService,
    DriverService? driverService,
    FavoriteLocationService? favoriteLocationService,
    RideService? rideService,
    QuoteLockState? quoteLock,
  }) : _quoteLock = quoteLock ?? QuoteLockState.instance,
       _locationService = locationService ?? LocationService(),
       _fareService = fareService ?? FareService(),
       _driverService = driverService ?? DriverService(),
       _favoriteLocationService =
           favoriteLocationService ?? FavoriteLocationService(),
       _rideService = rideService ?? RideService() {
    container?.listen<RideState>(rideNotifierProvider, (prev, next) {
      if (prev?.driverLocation != next.driverLocation &&
          next.driverLocation != null) {
        if (next.status == RideStatus.driverAccepted ||
            next.status == RideStatus.driverArrived) {
          updateArrivingPolyline();
        } else if (next.status == RideStatus.rideStarted) {
          updateRidingPolyline();
        }
      }
      // A ride that ended (canceled by the rider, the driver or for want of a
      // driver, or cleared after the receipt) leaves no old destination behind.
      if (prev != null &&
          prev.status != next.status &&
          (next.status == RideStatus.cancelled ||
              next.status == RideStatus.none) &&
          _wasLive(prev.status)) {
        resetBooking();
        return;
      }
      notifyListeners();
    });
    _quoteLock.addListener(_applyFreshQuote);
    _signedOutSub = SessionEvents.signedOut.listen((_) => clearAccountData());
  }

  StreamSubscription<void>? _signedOutSub;

  /// Bumped on sign-out, so a load still in flight cannot bring the old
  /// account's places back.
  int _accountGeneration = 0;

  /// Nothing of the signed-out account stays on Home for a guest or the next
  /// rider.
  void clearAccountData() {
    _accountGeneration++;
    _favoriteLocations = [];
    _recentLocations = [];
    _savedPlacesLoaded = false;
    _homeDataFailed = false;
    _isLoadingHomeData = false;
    passenger = null;
    ridingChosen = false;
    unawaited(RecentPassengers.clear());
    CancelNoticeState.instance.clear();
    notifyListeners();
  }

  final QuoteLockState _quoteLock;

  /// The server refused the booking's quote and sent a fresh one: it becomes
  /// the chosen class's fare, so the ticket shows what Confirm will book.
  void _applyFreshQuote() {
    final refresh = _quoteLock.pending;
    if (refresh == null) return;
    final type =
        refresh.freshQuote['vehicle_type']?.toString() ??
        refresh.vehicleType ??
        _selectedVehicleType;
    if (type == null) return;
    if (refresh.freshQuote['estimated_fare'] == null) {
      // No fare to show: drop the stale quote so Confirm cannot send it.
      _fareEstimates.remove(type);
    } else {
      _fareEstimates[type] = {...?_fareEstimates[type], ...refresh.freshQuote};
    }
    notifyListeners();
  }

  /// The quote the ticket shows for the chosen class, sent with the booking.
  /// USA: a card booking is held in Stripe's sheet before it is requested.
  bool get needsCardHold =>
      _paymentMethod == 'card' && selectedQuoteCurrency == 'USD';

  String? get selectedQuoteCurrency {
    final type = _selectedVehicleType;
    final c = type == null ? null : _fareEstimates[type]?['currency'];
    return c?.toString().toUpperCase();
  }

  int? _cardHoldId;

  /// US card booking (22 Dec, owner: nothing is charged or held before a
  /// driver accepts). Makes sure the rider has a saved card: with one the
  /// booking goes straight on; without, Stripe's sheet saves one (SetupIntent)
  /// and the backend confirms it. An older backend without the saved-card
  /// endpoints falls back to the card hold. Returns null when the booking may
  /// go ahead, or the message to show (empty: the rider closed the sheet).
  Future<String?> holdCardIfNeeded({
    CardHoldService? service,
    CardMethodsService? cards,
  }) async {
    _cardHoldId = null;
    if (!needsCardHold) return null;
    final methods = cards ?? CardMethodsService();
    final saved = await methods.list();
    if (saved.ok && saved.value!.isNotEmpty) return null;
    if (!saved.missing) {
      if (!saved.ok) return saved.message ?? '';
      final added = await methods.addCard();
      if (added.ok) return null;
      if (!added.missing) return added.message ?? '';
    }
    return _legacyHold(service);
  }

  Future<String?> _legacyHold(CardHoldService? service) async {
    final quoteId = selectedQuoteId;
    if (quoteId == null) return 'This fare has expired. Get a new one.';
    final outcome = await (service ?? CardHoldService()).hold(quoteId);
    if (outcome.ok) {
      _cardHoldId = outcome.holdId;
      return null;
    }
    return outcome.message ?? '';
  }

  /// The ride the rider asked for is still here to send again (after paying
  /// the unpaid trip that refused it).
  bool get canRebook =>
      _selectedVehicleType != null &&
      _pickupLocation != null &&
      _dropLocation != null;

  String? get selectedQuoteId {
    final type = _selectedVehicleType;
    final id = type == null ? null : _fareEstimates[type]?['quote_id'];
    final text = id?.toString();
    return (text == null || text.isEmpty) ? null : text;
  }

  @override
  void dispose() {
    _quoteLock.removeListener(_applyFreshQuote);
    _signedOutSub?.cancel();
    super.dispose();
  }

  List<PlaceSuggestion> _suggestions = [];
  bool _isLoadingSuggestions = false;
  Timer? _debounceTimer;

  PlaceDetails? _pickupLocation;
  PlaceDetails? _dropLocation;
  String? _pickupAddress;
  String? _dropAddress;
  List<LatLng> _polylineCoordinates = [];

  /// Bumped every time the drawn route is replaced or cleared, so a screen
  /// knows to redraw and refit the camera (closer drop or farther drop).
  int _routeRevision = 0;
  int get routeRevision => _routeRevision;

  /// The route request currently allowed to write. A slower, older request
  /// (the previous drop) must never overwrite the answer for the new one.
  int _routeToken = 0;

  /// Starts a route calculation for a changed drop: drops the old line and
  /// figures at once (a stale line to the previous drop must not stay on the
  /// map if the new directions fail or are slow) and returns the token.
  int _beginRoute() {
    _polylineCoordinates = [];
    _distance = null;
    _duration = null;
    _bounds = null;
    _routeRevision++;
    return ++_routeToken;
  }

  /// Stores directions for [token]; false when a newer request took over.
  bool _applyDirections(int token, Map<String, dynamic>? directions) {
    if (token != _routeToken) return false;
    if (directions != null) {
      _distance = directions['distance'];
      _duration = directions['duration'];
      _bounds = directions['bounds'];
      _polylineCoordinates = List<LatLng>.from(
        directions['polylineCoordinates'],
      );
    }
    _routeRevision++;
    return true;
  }

  String? _distance;
  String? _duration;
  Map<String, dynamic>? _bounds;
  bool _isLoadingRoute = false;

  List<Map<String, dynamic>> _nearbyDrivers = [];
  Map<String, Map<String, dynamic>> _fareEstimates = {};
  bool _isLoadingFares = false;
  String? _selectedVehicleType;

  List<FavoriteLocation> _favoriteLocations = [];
  List<Trip> _recentLocations = [];
  bool _isLoadingHomeData = false;
  LatLng? _precisePickupLocation;
  String? _precisePickupAddress;
  bool _showComingSoonOverlay = false;

  List<FavoriteLocation> get favoriteLocations => _favoriteLocations;

  /// The saved places came back from the server at least once, so an absent
  /// Home or Work really is unset ("Set home" rather than nothing).
  bool _savedPlacesLoaded = false;
  bool get savedPlacesLoaded => _savedPlacesLoaded;

  /// The saved-places API, for Account > Saved places and the place sheet.
  FavoriteLocationService get placesService => _favoriteLocationService;

  /// After an add, edit or delete elsewhere: Home's chips follow at once.
  void setSavedPlaces(List<FavoriteLocation> places) {
    _favoriteLocations = places;
    _savedPlacesLoaded = true;
    notifyListeners();
  }

  List<Trip> get recentLocations => _recentLocations;
  bool get isLoadingHomeData => _isLoadingHomeData;
  bool get showComingSoonOverlay => _showComingSoonOverlay;

  List<PlaceSuggestion> get suggestions => _suggestions;
  bool get isLoadingSuggestions => _isLoadingSuggestions;

  PlaceDetails? get pickupLocation => _pickupLocation;
  PlaceDetails? get dropLocation => _dropLocation;
  String? get pickupAddress => _pickupAddress;
  String? get destinationAddress => _dropAddress ?? _dropLocation?.name;
  List<LatLng> get polylineCoordinates => _polylineCoordinates;
  String? get distance => _distance;
  String? get duration => _duration;
  Map<String, dynamic>? get bounds => _bounds;
  bool get isLoadingRoute => _isLoadingRoute;

  List<Map<String, dynamic>> get nearbyDrivers => _nearbyDrivers;
  Map<String, Map<String, dynamic>> get fareEstimates => _fareEstimates;

  /// Set when no fare came back because the pickup or drop is outside every
  /// zone: the server's message, naming the area. The sheet shows it instead
  /// of "check your connection".
  String? _outsideArea;
  String? get outsideArea => _outsideArea;
  bool get isLoadingFares => _isLoadingFares;
  String? get selectedVehicleType => _selectedVehicleType;
  LatLng? get precisePickupLocation => _precisePickupLocation;

  LocationStatus get locationStatus => _locationStatus;
  bool get isLocationConfirmed => _locationStatus == LocationStatus.confirmed;
  bool get isRequestEnabled => isLocationConfirmed;

  Future<void> confirmLocation() async {
    _locationStatus = LocationStatus.loading;
    notifyListeners();

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _locationStatus = LocationStatus.failed;
          notifyListeners();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _locationStatus = LocationStatus.failed;
        notifyListeners();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
      ).timeout(const Duration(seconds: 10));

      _pickupLocation = PlaceDetails(
        placeId: 'current',
        name: 'Current Location',
        formattedAddress: '',
        latitude: position.latitude,
        longitude: position.longitude,
      );
      _locationStatus = LocationStatus.confirmed;
      notifyListeners();
      await _calculateRoute();
    } catch (e) {
      debugPrint('Error confirming location: $e');
      _locationStatus = LocationStatus.failed;
      notifyListeners();
    }
  }

  // Delegated Getters (Riverpod Sink)
  bool get isRequestingRide =>
      container?.read(rideNotifierProvider).status ==
      RideStatus.searchingDriver;

  /// Who the ride is for, when not the rider ("Who's riding?"); null is Me.
  Passenger? passenger;

  /// The rider answered "Who's riding?" for this booking, so Confirm does not
  /// ask again, even for a pickup away from them.
  bool ridingChosen = false;

  void chooseRider(Passenger? who) {
    passenger = who;
    ridingChosen = true;
    notifyListeners();
  }

  /// Where the phone is now, to tell whether the pickup is somewhere else.
  Future<LatLng?> Function() riderPosition = () async {
    try {
      // The last fix answers at once; only without one is a new one awaited.
      final p =
          await Geolocator.getLastKnownPosition() ??
          await currentOrLastKnownPosition(limit: const Duration(seconds: 4));
      return p == null ? null : LatLng(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  };

  dynamic get rideRequestResponse =>
      container?.read(rideNotifierProvider).rawResponse;
  LatLng? get driverLocation =>
      container?.read(rideNotifierProvider).driverLocation;
  String? get tripId => container?.read(rideNotifierProvider).tripId;
  bool get isDriverArriving =>
      container?.read(rideNotifierProvider).status ==
          RideStatus.driverArrived ||
      container?.read(rideNotifierProvider).status == RideStatus.driverAccepted;
  // How the rider pays, chosen before booking on the choose-a-ride screen.
  // Cash until the server says what else is open at this pickup
  // (`GET /ride/booking-options/`), so a failed call can only ever mean cash.
  String _paymentMethod = 'cash';
  bool _paymentPicked = false;
  List<String> _paymentMethods = const ['cash'];
  String get selectedPaymentMethod => _paymentMethod;
  List<String> get paymentMethods => List.unmodifiable(_paymentMethods);

  /// How the trip on screen is paid: the server's record first, else the
  /// booking choice. After a restart the choice is only the default, and a
  /// card trip read "Cash" (round 21).
  String get tripPaymentMethod {
    final raw = container?.read(rideNotifierProvider).rawResponse;
    if (raw != null) {
      if (paidByCardOnServer(raw)) return 'card';
      final m = raw['payment_method']?.toString().trim().toLowerCase();
      if (const {
        'cash',
        'card',
        'upi',
        'netbanking',
        'online',
        'wallet',
      }.contains(m)) {
        return m!;
      }
    }
    return _paymentMethod;
  }

  /// Set when the server says this pickup has no online payment because none
  /// is configured (`online_unavailable_reason`, servers/ride/rider_booking.py):
  /// the Pay by sheet says so instead of silently listing only cash.
  bool _onlineNotConfigured = false;
  bool get onlineNotConfigured => _onlineNotConfigured;

  /// True once the server listed this rider's payment methods. Until then
  /// [paymentMethods] is only the local default and says nothing about what
  /// the server allows (cash can be disabled per rider or per market).
  bool _paymentOptionsLoaded = false;
  bool get paymentOptionsLoaded => _paymentOptionsLoaded;

  void selectPaymentMethod(String method) {
    _paymentPicked = true;
    if (_paymentMethod == method) return;
    _paymentMethod = method;
    notifyListeners();
  }

  /// Loads how the rider can pay at [pickup]. Keeps what the rider already
  /// chose; otherwise takes the server's default (the method last used).
  Future<void> loadPaymentOptions(LatLng pickup) async {
    final payment = (await _fareService.bookingOptions(
      pickup.latitude,
      pickup.longitude,
    ))?['payment'];
    if (payment is! Map) return;
    _onlineNotConfigured =
        (payment['online_unavailable_reason']?.toString() ?? '').isNotEmpty;
    final methods = <String>[
      for (final m in (payment['methods'] as List? ?? const []))
        if (m is String && m.isNotEmpty) m,
    ];
    if (methods.isEmpty) return;
    _paymentMethods = methods;
    _paymentOptionsLoaded = true;
    final def = payment['default']?.toString();
    if (!methods.contains(_paymentMethod) || !_paymentPicked) {
      _paymentMethod = (def != null && methods.contains(def))
          ? def
          : methods.first;
    }
    notifyListeners();
  }

  /// The "city not live yet" line from the fare estimate, when it said so.
  /// Fares still show; booking shows this instead (see [BookingRefusalState]).
  String? get launchingMessage {
    for (final e in _fareEstimates.values) {
      final l = e['launching'];
      if (l is Map && l['code']?.toString() == 'CITY_NOT_LIVE') {
        final m = l['message']?.toString() ?? '';
        return m.isEmpty ? "We're not in your area yet." : m;
      }
    }
    return null;
  }

  bool get isTripInProgress {
    final status = container?.read(rideNotifierProvider).status;
    return status == RideStatus.driverAccepted ||
        status == RideStatus.rideStarted ||
        status == RideStatus.searchingDriver ||
        status == RideStatus.driverArrived;
  }

  bool get driverReachedPickup {
    final status = container?.read(rideNotifierProvider).status;
    return status == RideStatus.driverArrived ||
        status == RideStatus.rideStarted;
  }

  /// The address of a map point, for the pickup the rider dragged to.
  Future<String?> addressFor(LatLng point) => _locationService
      .getAddressFromCoordinates(point.latitude, point.longitude);

  void setPrecisePickupLocation(LatLng location, {String? address}) {
    _precisePickupAddress = address;
    if (_precisePickupLocation == location) return;
    _precisePickupLocation = location;
    notifyListeners();
    _calculateRoute();
  }

  void resetSessionToken() {
    _sessionToken = const Uuid().v4();
  }

  void clearSuggestions() {
    _suggestions = [];
    notifyListeners();
  }

  Future<void> fetchSuggestions(String query) async {
    if (query.length < 4) {
      clearSuggestions();
      return;
    }

    if (_sessionToken.isEmpty) resetSessionToken();

    _isLoadingSuggestions = true;
    notifyListeners();

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      final results = await _locationService.getPlaceAutocomplete(
        query,
        _sessionToken,
        near: _precisePickupLocation ?? _pickupLocation?.latLng,
      );
      _suggestions = results;
      _isLoadingSuggestions = false;
      notifyListeners();
    });
  }

  Future<void> fetchNearbyDrivers(LatLng location) async {
    final drivers = await _driverService.getNearbyDrivers(
      lat: location.latitude,
      lng: location.longitude,
    );
    _nearbyDrivers = drivers;
    notifyListeners();
  }

  bool _homeDataFailed = false;

  /// Recent places could not be loaded: Home shows the error and Try again
  /// instead of "places appear here".
  bool get homeDataFailed => _homeDataFailed;

  /// Saved and recent places, each on its own and capped at kLoadTimeout.
  /// A refused session is handled by ApiService (sign-out to Log in).
  Future<void> fetchDynamicHomeData() async {
    // Signed out (no token): nothing to load, and nothing left waiting.
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('access_token') == null) return;

    _isLoadingHomeData = true;
    _homeDataFailed = false;
    final account = _accountGeneration;
    notifyListeners();

    await Future.wait([
      _favoriteLocationService
          .fetchFavoriteLocations()
          .timeout(kLoadTimeout)
          .then((f) {
            if (account != _accountGeneration) return f;
            _savedPlacesLoaded = true;
            return _favoriteLocations = f;
          })
          .catchError((Object e) {
            debugPrint('Saved places failed: $e');
            return _favoriteLocations;
          }),
      _rideService
          .loadRideHistory()
          .then((all) {
            if (account != _accountGeneration) return all;
            _recentLocations = distinctRecentTrips(
              all.where((t) => t.status.toLowerCase() == 'completed'),
            );
            return all;
          })
          .catchError((Object e) {
            debugPrint('Recent places failed: $e');
            if (_recentLocations.isEmpty) _homeDataFailed = true;
            return <Trip>[];
          }),
    ]);
    _isLoadingHomeData = false;
    notifyListeners();
  }

  Future<String?> checkActiveRide() async {
    await container?.read(rideNotifierProvider.notifier).loadInitialState();
    final rideState = container?.read(rideNotifierProvider);
    final status = rideState?.status;

    // Sync MapProvider fields from the persisted RideState
    if (rideState != null && status != null && status != RideStatus.none) {
      _distance = rideState.distance ?? _distance;
      _duration = rideState.duration ?? _duration;

      if (rideState.pickupLocation != null) {
        _pickupLocation = rideState.pickupLocation;
      }
      if (rideState.dropLocation != null) {
        _dropLocation = rideState.dropLocation;
      }

      notifyListeners();

      // Recalculate polyline based on current ride phase
      if (status == RideStatus.rideStarted) {
        updateRidingPolyline();
      } else if (status == RideStatus.driverAccepted ||
          status == RideStatus.driverArrived) {
        updateArrivingPolyline();
      }
    }

    if (status == RideStatus.searchingDriver) return 'searching';
    if (status == RideStatus.driverAccepted) return 'accept';
    if (status == RideStatus.driverArrived) return 'arrive';
    if (status == RideStatus.rideStarted) return 'active';
    return null;
  }

  Future<void> saveLocation(String address, double lat, double lng) async {
    final success = await _favoriteLocationService.saveFavoriteLocation(
      address,
      lat,
      lng,
    );
    if (success) {
      await fetchDynamicHomeData();
    }
  }

  Future<void> deleteLocation(int id) async {
    final success = await _favoriteLocationService.deleteFavoriteLocation(id);
    if (success) {
      await fetchDynamicHomeData();
    }
  }

  Future<void> toggleFavorite({
    required String address,
    required double lat,
    required double lng,
    int? existingId,
  }) async {
    if (existingId != null) {
      await deleteLocation(existingId);
    } else {
      await saveLocation(address, lat, lng);
    }
  }

  Future<void> setPickupLocation(
    String placeId, {
    String? defaultName,
    LatLng? presetLocation,
  }) async {
    if (presetLocation != null) {
      _pickupLocation = PlaceDetails(
        placeId: placeId,
        name: defaultName ?? 'Current Location',
        formattedAddress: '',
        latitude: presetLocation.latitude,
        longitude: presetLocation.longitude,
      );
      notifyListeners();
      await _calculateRoute();
      return;
    }

    if (_sessionToken.isEmpty) resetSessionToken();

    final details = await _locationService.getPlaceDetails(
      placeId,
      _sessionToken,
    );
    if (details != null) {
      _pickupLocation = details;
      resetSessionToken();
      clearSuggestions();
      await _calculateRoute();
    }
  }

  Future<void> setDropLocation(String placeId) async {
    if (_sessionToken.isEmpty) resetSessionToken();

    final details = await _locationService.getPlaceDetails(
      placeId,
      _sessionToken,
    );
    if (details != null) {
      _dropLocation = details;
      resetSessionToken();
      clearSuggestions();
      await _calculateRoute();
    }
  }

  Future<void> prepareAndCalculateRoute({
    LatLng? presetPickup,
    required String pickupName,
    required String dropPlaceId,
    String? dropName,
  }) async {
    _isLoadingRoute = true;
    notifyListeners();

    int? token;
    try {
      if (_sessionToken.isEmpty) resetSessionToken();

      if (presetPickup != null) {
        _pickupLocation = PlaceDetails(
          placeId: 'current',
          name: pickupName,
          formattedAddress: '',
          latitude: presetPickup.latitude,
          longitude: presetPickup.longitude,
        );
      } else if (_pickupLocation == null) {
        _isLoadingRoute = false;
        notifyListeners();
        return;
      }

      // Validate the pickup location is within the service area
      final pickupLatLng = _pickupLocation!.latLng;
      if (!ServiceAreaService.isPickupWithinServiceArea(pickupLatLng)) {
        debugPrint('Pickup location outside our service area: $pickupLatLng');
        // Show the coming soon overlay
        triggerComingSoonOverlay();
        return;
      }

      _failedDrop = null;
      final dropDetails = await _locationService.getPlaceDetails(
        dropPlaceId,
        _sessionToken,
      );
      if (dropDetails == null) {
        // Kept for Retry. The previous drop's route and fares must not stay up.
        _failedDrop = (placeId: dropPlaceId, name: dropName);
        _dropLocation = null;
        _fareEstimates = {};
        _beginRoute();
      } else {
        // A saved or recent place arrives as bare coordinates; keep its name.
        final named =
            dropName != null &&
            dropName.trim().isNotEmpty &&
            dropPlaceId.contains(',');
        _dropLocation = named
            ? PlaceDetails(
                placeId: dropDetails.placeId,
                name: dropName.trim(),
                formattedAddress: dropDetails.formattedAddress,
                latitude: dropDetails.latitude,
                longitude: dropDetails.longitude,
              )
            : dropDetails;
        resetSessionToken();
        clearSuggestions();

        token = _beginRoute();
        notifyListeners();
        final directions = await _locationService.getDirections(
          origin: _precisePickupLocation ?? _pickupLocation!.latLng,
          destination: _dropLocation!.latLng,
        );

        if (!_applyDirections(token, directions)) return;
        await _faresForRoute(token, directions);
      }
    } catch (e) {
      debugPrint('Route preparation error: \$e');
    } finally {
      // Only the latest request ends the spinner; an older one that was
      // overtaken leaves it to the newer.
      if (token == null || token == _routeToken) {
        _isLoadingRoute = false;
        notifyListeners();
      }
    }
  }

  /// A ride that was past the search (a driver had it) ended: cancelled by the
  /// driver, or cleared. A search that ends is reset where the rider leaves it
  /// ([cancelRideRequest], the no-driver sheet): returning to the booking after
  /// a refused quote must keep its fares.
  static bool _wasLive(RideStatus s) =>
      s != RideStatus.none &&
      s != RideStatus.searchingDriver &&
      s != RideStatus.cancelled;

  int _bookingResetRevision = 0;

  /// Counts booking resets; Home clears its "Where to?" text and takes the
  /// pickup from the phone again when this changes.
  int get bookingResetRevision => _bookingResetRevision;

  /// Forgets the last pickup, destination and fares so the next booking starts
  /// empty.
  void resetBooking() {
    _dropAddress = null;
    _pickupAddress = null;
    _failedDrop = null;
    _fareEstimates = {};
    _selectedVehicleType = null;
    _isLoadingFares = false;
    _bookingResetRevision++;
    resetRoute();
  }

  void resetRoute() {
    _pickupLocation = null;
    _dropLocation = null;
    _precisePickupLocation = null;
    _precisePickupAddress = null;
    passenger = null;
    ridingChosen = false;
    _polylineCoordinates = [];
    _distance = null;
    _duration = null;
    _bounds = null;
    _routeToken++;
    _routeRevision++;
    _isLoadingRoute = false;
    notifyListeners();
  }

  Future<void> _calculateRoute() async {
    if (_pickupLocation == null || _dropLocation == null) return;

    // Validate the pickup location is within the service area
    final pickupLatLng = _pickupLocation!.latLng;
    if (!ServiceAreaService.isPickupWithinServiceArea(pickupLatLng)) {
      debugPrint(
        '_calculateRoute: Pickup location outside our service area, skipping route calculation',
      );
      triggerComingSoonOverlay();
      return;
    }

    _isLoadingRoute = true;
    notifyListeners();

    final token = _beginRoute();
    try {
      final directions = await _locationService.getDirections(
        origin: _precisePickupLocation ?? _pickupLocation!.latLng,
        destination: _dropLocation!.latLng,
      );

      if (!_applyDirections(token, directions)) return;
      await _faresForRoute(token, directions);
    } finally {
      if (token == _routeToken) {
        _isLoadingRoute = false;
        notifyListeners();
      }
    }
  }

  /// Fares for the route just stored, or none when the route for the current
  /// drop could not be had (the previous drop's fares must not stay up).
  Future<void> _faresForRoute(
    int token,
    Map<String, dynamic>? directions,
  ) async {
    if (directions == null) {
      _fareEstimates = {};
      _selectedVehicleType = null;
      _isLoadingFares = false;
      notifyListeners();
      return;
    }
    final kmMatch = RegExp(r'(\d+\.?\d*)').firstMatch(_distance ?? '');
    final minMatch = RegExp(r'(\d+)').firstMatch(_duration ?? '');
    if (kmMatch != null && minMatch != null) {
      await _estimateAllFares(
        double.parse(kmMatch.group(1)!),
        int.parse(minMatch.group(1)!),
        token,
      );
    }
  }

  Future<void> _estimateAllFares(double km, int mins, int token) async {
    if (_pickupLocation == null || _dropLocation == null) return;
    // The drop this km/min belong to; a later drop change must not mix in.
    final drop = _dropLocation!;

    _isLoadingFares = true;
    _fareEstimates = {};
    _outsideArea = null;
    _fareService.lastOutsideArea = null;
    // A code applied to the previous quote says nothing about this one.
    PromoSelection.instance.clear();
    // Nor does a "fare updated" line about the previous quote.
    _quoteLock.clear();
    notifyListeners();

    final effectivePickup = _precisePickupLocation ?? _pickupLocation!.latLng;
    final types =
        await _fareService.vehicleTypesAt(
          effectivePickup.latitude,
          effectivePickup.longitude,
        ) ??
        kFallbackVehicleTypes;
    if (token != _routeToken) return;
    // An empty list is the server saying nothing is priced here.
    if (types.isEmpty) _outsideArea = '';

    final results = await Future.wait([
      for (final type in types)
        _fareService.estimateFare(
          pickupLat: effectivePickup.latitude,
          pickupLng: effectivePickup.longitude,
          destinationLat: drop.latitude,
          destinationLng: drop.longitude,
          distanceKm: km,
          durationMin: mins,
          vehicleType: type,
        ),
    ]);
    if (token != _routeToken) return;
    for (var i = 0; i < types.length; i++) {
      final estimate = results[i];
      if (estimate == null || estimate['estimated_fare'] == null) continue;
      estimate['time_to_drop'] = (km / vehicleClassSpeedKmh(types[i]) * 60)
          .round();
      _fareEstimates[types[i]] = estimate;
    }
    if (_fareEstimates.isEmpty && types.isNotEmpty) {
      _outsideArea = _fareService.lastOutsideArea;
    }
    // A class chosen for the previous route may not be priced on this one.
    if (_selectedVehicleType != null &&
        !_fareEstimates.containsKey(_selectedVehicleType)) {
      _selectedVehicleType = null;
    }
    _isLoadingFares = false;
    notifyListeners();
  }

  void selectVehicleType(String? type) {
    if (_selectedVehicleType == type) return;
    _selectedVehicleType = type;
    // The preview was for the other vehicle's fare.
    PromoSelection.instance.clear();
    notifyListeners();
  }

  /// After a restart the booking screens know nothing: takes the pickup,
  /// drop and class back from the restored trip. True when pickup and drop
  /// are known.
  bool adoptRestoredTrip() {
    final ride = container?.read(rideNotifierProvider);
    var changed = false;
    if (ride != null) {
      if (_pickupLocation == null && ride.pickupLocation != null) {
        _pickupLocation = ride.pickupLocation;
        changed = true;
      }
      if (_dropLocation == null && ride.dropLocation != null) {
        _dropLocation = ride.dropLocation;
        changed = true;
      }
      if (_selectedVehicleType == null && ride.vehicleType != null) {
        _selectedVehicleType = ride.vehicleType;
        changed = true;
      }
    }
    if (changed) notifyListeners();
    return _pickupLocation != null && _dropLocation != null;
  }

  /// Asks for the route and fares of the adopted trip again (the old quote is
  /// gone), for the choose-ride screen to show.
  Future<void> requoteAdoptedTrip() async {
    final keep = _selectedVehicleType;
    _fareEstimates = {};
    await _calculateRoute();
    _selectedVehicleType ??= keep;
    notifyListeners();
  }

  Future<void> requestRide({BuildContext? context}) async {
    debugPrint(
      "MapProvider: requestRide called. Vehicle: $_selectedVehicleType, Pickup: ${_pickupLocation?.name}, Drop: ${_dropLocation?.name}",
    );
    if (_selectedVehicleType == null ||
        _pickupLocation == null ||
        _dropLocation == null) {
      debugPrint(
        "MapProvider: requestRide aborted due to missing REQUIRED fields.",
      );
      return;
    }

    final kmMatch = RegExp(r'(\d+\.?\d*)').firstMatch(_distance ?? '');

    final minMatch = RegExp(r'(\d+)').firstMatch(_duration ?? '');
    final km = kmMatch != null ? double.parse(kmMatch.group(1)!) : 0.0;
    final mins = minMatch != null ? int.parse(minMatch.group(1)!) : 0;
    final effectivePickup = _precisePickupLocation ?? _pickupLocation!.latLng;
    // Read before the line below is cleared: this is the fare on the ticket.
    final quoteId = selectedQuoteId;
    // 16 Nov: read with the quote, before any await. The search screen can
    // start twice; the second call used to read null after the first cleared
    // it, its frame (no hold) was the one sent, and a US card trip was booked
    // with nothing to capture ("waiting for payment").
    final cardHoldId = _cardHoldId;
    _quoteLock.clear();

    container
        ?.read(rideNotifierProvider.notifier)
        .setSearching(
          pickup: _pickupLocation,
          drop: _dropLocation,
          vehicleType: _selectedVehicleType,
          distance: _distance,
          duration: _duration,
          passengerName: passenger?.name,
        );

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token') ?? '';
    debugPrint(
      "MapProvider: Retrieved token: ${token.isNotEmpty ? 'YES' : 'NO'}. Calling WebSocketService.requestRide...",
    );

    container
        ?.read(webSocketServiceProvider)
        .requestRide(
          token: token,
          pickupLat: effectivePickup.latitude,
          pickupLng: effectivePickup.longitude,
          destinationLat: _dropLocation!.latitude,
          destinationLng: _dropLocation!.longitude,
          distanceKm: km,
          durationMin: mins,
          pickupAddress: _precisePickupAddress ?? _pickupLocation!.name,
          destinationAddress: _dropLocation!.name,
          vehicleType: _selectedVehicleType!,
          paymentMethod: selectedPaymentMethod,
          promoCode: PromoSelection.instance.code,
          quoteId: quoteId,
          cardHoldId: cardHoldId,
          passengerName: passenger?.name,
          passengerPhone: passenger?.phone,
        );
  }

  /// True when the last cancellation did not reach the server.
  ///
  /// The local state is cleared either way, so the rider is never stranded
  /// in a ride they cannot leave -- but if the server did not accept the
  /// cancellation the trip is still live and a driver may still arrive, so
  /// that is not something to swallow. Surfacing this in the UI is the
  /// remaining piece; the flag and the error log exist now.
  bool cancelMayNotHaveReachedServer = false;

  /// Tear down local ride state WITHOUT asking the server to cancel.
  ///
  /// For a ride that is over on the server's terms -- completed and paid --
  /// where the app just needs to stop showing it.
  ///
  /// This existed only as a side effect of `cancelRideRequest`, and the
  /// payment-success path called that to get it. Once cancellation became
  /// server-confirmed, that call started trying to CANCEL a trip that had
  /// just been paid for: the server would refuse it, the rider would be told
  /// "we could not cancel your ride", and the completed ride would stay on
  /// screen. Two different intents were sharing one method; now they do not.
  Future<void> clearRideStateLocally() async {
    // Called once the rider is done with the receipt: it never reopens.
    await ClosedReceipts.add(
      container?.read(rideNotifierProvider).tripId ?? tripId,
    );
    await container?.read(rideNotifierProvider.notifier).clearState();
    container?.read(webSocketServiceProvider).disconnectAll();
    notifyListeners();
  }

  /// Cancel the booked ride. Returns true only when the SERVER confirmed it.
  ///
  /// SERVER CONFIRMATION COMES FIRST, AND THAT IS THE POINT
  /// ------------------------------------------------------
  /// This used to clear local state unconditionally. Combined with the
  /// missing `reason` -- which made the server refuse every cancellation --
  /// the rider was shown "cancelled" for a trip that was still live, with a
  /// driver still being dispatched to them. Clearing first turns a failed
  /// cancellation into a silent one.
  ///
  /// So nothing local is torn down until the server says the trip is
  /// cancelled. When it refuses, or the request times out, the trip state is
  /// LEFT INTACT: the ride really is still live, the driver really may still
  /// arrive, and the rider needs to keep seeing it so they can retry. A
  /// rider looking at a ride they tried to cancel is uncomfortable; a rider
  /// looking at an empty screen while a driver drives to them is worse.
  ///
  /// There is one exception. With no `tripId` there is nothing booked
  /// server-side -- the rider is cancelling a local search -- so there is
  /// nothing to confirm and the local teardown is the whole operation.
  Future<bool> cancelRideRequest({String? reason}) async {
    final currentTripId = tripId;
    // The rider's own cancel never raises the "who cancelled" notice.
    if (currentTripId != null) {
      container?.read(rideNotifierProvider.notifier).ownCancel(currentTripId);
    }
    cancelMayNotHaveReachedServer = false;

    if (currentTripId != null) {
      var accepted = false;
      try {
        final token = await TokenStore.readAccessToken() ?? '';
        if (token.isNotEmpty) {
          accepted = await _rideService.cancelTrip(
            token,
            currentTripId,
            reason: reason,
          );
        }
      } catch (e) {
        debugPrint('Error cancelling trip on backend: $e');
      }

      if (!accepted) {
        // Recoverable state preserved deliberately: the trip pointer, the
        // socket and the ride state all stay as they are.
        cancelMayNotHaveReachedServer = true;
        debugPrint(
          'Cancellation was NOT confirmed for trip $currentTripId; the trip '
          'is still live and the local state is kept so the rider can see '
          'it and retry.',
        );
        notifyListeners();
        return false;
      }
    }

    // Confirmed by the server, or there was nothing booked to confirm.
    // Awaited: the persisted active-trip pointer must be gone before the UI
    // reports the ride over.
    resetBooking();
    await container?.read(rideNotifierProvider.notifier).clearState();
    container?.read(webSocketServiceProvider).disconnectAll();
    notifyListeners();
    return true;
  }

  Future<void> updateRidingPolyline() async {
    final driverLoc = driverLocation;
    final dropLoc = _dropLocation?.latLng;

    if (driverLoc == null || dropLoc == null) return;

    final directions = await _locationService.getDirections(
      origin: driverLoc,
      destination: dropLoc,
    );

    if (directions != null) {
      _polylineCoordinates = List<LatLng>.from(
        directions['polylineCoordinates'],
      );
      _distance = directions['distance'];
      _duration = directions['duration'];
      _bounds = directions['bounds'];
      notifyListeners();
    }
  }

  Future<void> updateArrivingPolyline() async {
    final driverLoc = driverLocation;
    final pickupLoc = _precisePickupLocation ?? _pickupLocation?.latLng;

    if (driverLoc == null || pickupLoc == null) return;

    final directions = await _locationService.getDirections(
      origin: driverLoc,
      destination: pickupLoc,
    );

    if (directions != null) {
      _polylineCoordinates = List<LatLng>.from(
        directions['polylineCoordinates'],
      );
      _distance = directions['distance'];
      _duration = directions['duration'];
      _bounds = directions['bounds'];
      notifyListeners();
    }
  }

  void triggerComingSoonOverlay() {
    _showComingSoonOverlay = true;
    notifyListeners();
  }

  void dismissComingSoonOverlay() {
    _showComingSoonOverlay = false;
    notifyListeners();
  }

  /// A drop whose place details could not be read.
  ({String placeId, String? name})? _failedDrop;

  /// "Retry" on the fares screen: asks again for whatever failed.
  Future<void> retryFares() async {
    final drop = _failedDrop;
    if (drop == null || _pickupLocation == null) return fetchFareEstimates();
    await prepareAndCalculateRoute(
      pickupName: _pickupLocation!.name,
      dropPlaceId: drop.placeId,
      dropName: drop.name,
    );
  }

  /// Public method to fetch fare estimates manually
  /// This can be called when fare estimates need to be refreshed
  Future<void> fetchFareEstimates() async {
    if (_pickupLocation == null || _dropLocation == null) {
      debugPrint(
        'Cannot fetch fare estimates: pickup or drop location is null',
      );
      return;
    }
    // Round 21: the rider has moved on to a new booking; the cancel notice above the
    // screen pushed "Confirm pickup and book" off a small screen.
    CancelNoticeState.instance.clear();

    // Check if we have distance and duration from route calculation
    final kmMatch = RegExp(r'(\d+\.?\d*)').firstMatch(_distance ?? '');
    final minMatch = RegExp(r'(\d+)').firstMatch(_duration ?? '');

    if (kmMatch == null || minMatch == null) {
      debugPrint(
        'Cannot fetch fare estimates: distance or duration not available',
      );
      // Try to recalculate the route first
      await _calculateRoute();
      return;
    }

    final km = double.parse(kmMatch.group(1)!);
    final mins = int.parse(minMatch.group(1)!);

    await _estimateAllFares(km, mins, _routeToken);
  }
}
