import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/foundation.dart';

import 'ride_state.dart';
import '../core/app_config.dart';
import '../core/market/booking_refusal.dart';
import '../core/promo/promo_messages.dart';
import '../core/promo/promo_selection.dart';
import '../core/pricing/quote_lock.dart';
import '../core/trip_eta.dart';
import '../services/models/location_model.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../services/websocket_service.dart';
import '../services/ride_service.dart';
import '../l10n/current_strings.dart';
import '../core/cancel_notice.dart';
import '../services/ride_foreground_link.dart';

/// Injection seam for the ride API.
///
/// RideNotifier used to build its RideService inline, which left no way to
/// substitute a fake -- so the ride-state-recovery tests could never run against
/// anything but the real network, and in practice never ran at all. Recovery after
/// an app kill or a network outage is one of the behaviours a rider notices most,
/// so it needs to be testable.
///
/// Overriding this provider is the supported way to do that:
///   ProviderContainer(overrides: [rideServiceProvider.overrideWithValue(fake)])
final rideServiceProvider = Provider<RideService>((ref) => RideService());

/// Told the outcome of every launch and resume recovery.
final rideRecoveredProvider = Provider<void Function(RideState)>(
  (ref) => syncRideNotification,
);

final rideNotifierProvider = NotifierProvider<RideNotifier, RideState>(
  RideNotifier.new,
);

/// The server's "nobody accepted" sentence, used when the frame has none.
/// The pickup and drop of a trip payload (`pickup_lat`/`pickup_long`,
/// `destination_lat`/`destination_long` and the addresses), so a restored
/// trip centres its map on the trip and can draw the route. Either may be
/// null when the payload lacks it. The first map that has coordinates wins.
({PlaceDetails? pickup, PlaceDetails? drop}) tripPlacesFrom(
  Iterable<dynamic> payloads,
) {
  double? num_(dynamic v) => double.tryParse('${v ?? ''}');
  PlaceDetails? pickup;
  PlaceDetails? drop;
  for (final p in payloads) {
    if (p is! Map) continue;
    final plat = num_(p['pickup_lat']);
    final plng = num_(p['pickup_long'] ?? p['pickup_lng']);
    if (pickup == null && plat != null && plng != null) {
      final a = (p['pickup_address'] ?? '').toString();
      pickup = PlaceDetails(
        placeId: 'restored_pickup',
        name: a.isEmpty ? sgStringsNow().pickupLabel : a,
        formattedAddress: a,
        latitude: plat,
        longitude: plng,
      );
    }
    final dlat = num_(p['destination_lat'] ?? p['drop_lat']);
    final dlng = num_(
      p['destination_long'] ?? p['destination_lng'] ?? p['drop_lng'],
    );
    if (drop == null && dlat != null && dlng != null) {
      final a = (p['destination_address'] ?? '').toString();
      drop = PlaceDetails(
        placeId: 'restored_drop',
        name: a.isEmpty ? sgStringsNow().dropLabel : a,
        formattedAddress: a,
        latitude: dlat,
        longitude: dlng,
      );
    }
  }
  return (pickup: pickup, drop: drop);
}

String get kNoDriverMessage => sgStringsNow().msgNoDriver;

/// Said when the server never acknowledged the booking.
String get kSearchUnreachableMessage => sgStringsNow().msgSearchUnreachable;

String get _kBookingFailedMessage => sgStringsNow().msgBookingFailed;

String get _kDispatchFailedMessage => sgStringsNow().msgDispatchFailed;

/// Classifies [message] the moment it is stored, while it is still in the
/// language it was written in.
SearchFailureKind _searchFailureKindOf(String message) {
  if (message == kNoDriverMessage) return SearchFailureKind.noDriver;
  if (message == kSearchUnreachableMessage)
    return SearchFailureKind.unreachable;
  if (message == _kBookingFailedMessage) return SearchFailureKind.bookingFailed;
  if (message == _kDispatchFailedMessage)
    return SearchFailureKind.dispatchFailed;
  return SearchFailureKind.server;
}

/// What the rider reads for a stored failure, in the language now chosen.
/// Server-written text is shown as the server wrote it.
String searchFailureText(SearchFailureKind? kind, String stored) {
  final l = sgStringsNow();
  return switch (kind) {
    SearchFailureKind.noDriver => l.msgNoDriver,
    SearchFailureKind.unreachable => l.msgSearchUnreachable,
    SearchFailureKind.bookingFailed => l.msgBookingFailed,
    SearchFailureKind.dispatchFailed => l.msgDispatchFailed,
    _ => stored,
  };
}

/// Server messages written for developers, not riders.
const _technicalMessages = {
  'Failed to create trip',
  'Internal server error',
  'Invalid JSON',
};

/// The sentence that ends a driver search, or null if [frame] does not end
/// one. Covers every frame the booking socket uses to say "no": a refused
/// request, a search that could not start, and the accept deadline passing
/// with nobody (backend `auto_cancel_trip`).
@visibleForTesting
String? searchFailureFor(Map<String, dynamic> frame) {
  final type = frame['type'];
  final message = frame['message']?.toString().trim();
  final hasMessage = message != null && message.isNotEmpty;
  if (type == 'error') {
    if (!hasMessage ||
        _technicalMessages.contains(message) ||
        message.contains('_lat')) {
      return _kBookingFailedMessage;
    }
    return message;
  }
  if (type == 'dispatch_failed') {
    return hasMessage ? message : _kDispatchFailedMessage;
  }
  if ((type == 'trip_update' || type == 'trip_status_update') &&
      frame['status'] == 'cancel' &&
      frame['reason'] == 'no_driver_accepted') {
    return hasMessage ? message : kNoDriverMessage;
  }
  return null;
}

/// Maps a backend trip status_code onto a rider-facing RideStatus.
///
/// The canonical list lives in the backend's TripStatus.status_code choices:
/// requested, accepted, reached, in_progress, completed, cancelled.
///
/// Both recovery paths used to branch on 'arrived' and 'started', neither of
/// which the backend ever sends, and silently fell through to the current status
/// for anything unrecognised. A rider whose app restarted while the driver was
/// waiting at the pickup point therefore recovered to RideStatus.none -- no
/// active ride shown at all, while a driver sat outside. 'requested' was
/// unmapped too, so recovering mid-search failed the same way. The live
/// WebSocket handler had 'reached' right; only recovery was wrong.
///
/// Returns null for a status this app does not know, so callers can log it
/// instead of pretending nothing changed.
RideStatus? rideStatusFromBackendCode(String code) {
  switch (code) {
    case 'requested':
      return RideStatus.searchingDriver;
    case 'accepted':
      return RideStatus.driverAccepted;
    case 'reached':
      return RideStatus.driverArrived;
    case 'in_progress':
      return RideStatus.rideStarted;
    case 'completed':
      return RideStatus.paymentPending;
    case 'cancelled':
      return RideStatus.cancelled;
  }
  return null;
}

/// A completed trip whose payment is settled is over: nothing to show.
///
/// `/ride/active/` returns a trip completed in the last hour whether or not
/// it was paid, and both recovery paths mapped every `completed` trip to
/// "payment pending". A rider who had paid cash saw a yellow "Payment Pending
/// for your last ride" banner for an hour (PRODUCT_AUDIT §2, Home).
bool isSettledCompletedTrip(dynamic trip) {
  if (trip is! Map || trip['status']?.toString() != 'completed') return false;
  final payment = trip['payment_status']?.toString();
  return payment == 'completed' || payment == 'not_charged';
}

/// A completed trip whose receipt the rider already closed stays closed,
/// unless the server says its payment FAILED.
///
/// Closing the receipt is the rider's answer to "how will you pay": paid
/// online (verified), paid by the card held at booking, or cash handed to the
/// driver. The server's `payment_status` can still read `pending` for a while
/// after that: a USA card is captured by a task after the trip completes
/// (servers/payments/card_hold.py, `capture_for_trip`), a Razorpay payment
/// left `authorized` settles by webhook, and cash waits for the driver to
/// confirm it. Recovery used to treat every such trip as unpaid, so a rider
/// who had just paid and closed the receipt came back to Home to "Your last
/// ride is waiting for payment" and was sent to the payment screen again.
/// A failed payment (a card capture the bank refused) is still owed, and is
/// the one case that reopens.
bool closedReceiptStaysClosed(dynamic trip) {
  if (trip is! Map || trip['status']?.toString() != 'completed') return false;
  return trip['payment_status']?.toString() != 'failed';
}

/// The server settled the trip's fare online (verify, webhook or the
/// reconciliation poll all write `payment_method: online`).
bool settledOnline(dynamic trip) =>
    isSettledCompletedTrip(trip) &&
    trip['payment_method']?.toString().trim().toLowerCase() == 'online';

/// What an online fare was paid with, from the trip record's `paid_with` (the
/// gateway payment's own method). Unknown reads "online": a card payment once
/// read "PAID BY UPI" because the label was a guess (QA, 17 Dec).
String paidOnlineMethod(dynamic trip) {
  final m = trip is Map
      ? trip['paid_with']?.toString().trim().toLowerCase()
      : null;
  return const {'card', 'upi', 'netbanking'}.contains(m) ? m! : 'online';
}

const _liveHolds = {'authorised', 'captured'};

/// The trip record says the fare is on a card (the USA card held at booking).
/// A settled card trip must never read as "cash received" (US QA trip
/// TV-261211-YCPG, 11 Dec: paid by card, shown as PAID BY CASH).
bool paidByCardOnServer(dynamic trip) {
  if (trip is! Map) return false;
  // The server sends the hold as an object (`{'status': 'captured'}`); older
  // payloads sent `true`. A released or failed hold is not a card payment.
  final held = trip['card_held'];
  final holdLive =
      held == true ||
      (held is Map && _liveHolds.contains(held['status']?.toString()));
  // The trip's own method wins: a US rider who switched to cash keeps a
  // released hold, and that trip is cash.
  final method = trip['payment_method']?.toString().trim().toLowerCase() ?? '';
  if (method.isEmpty) return holdLive;
  // India's "card" is paid online at the end (Razorpay checkout), never held
  // at booking (QA trip, 17 Dec: "Paid by card" with no checkout shown).
  final usd = trip['currency']?.toString().toUpperCase() == 'USD';
  return method == 'card' && (holdLive || usd);
}

/// Trips whose receipt the rider has closed (Done on the receipt).
///
/// A trip paid by itself (a card charged at drop, cash the driver confirmed)
/// used to be cleared on resume, so a rider whose app was in the background
/// at drop landed on Home with no receipt and no tip (launch round 2, trip
/// 228). Such a trip now opens the receipt until the rider closes it.
class ClosedReceipts {
  static const _key = 'closed_receipt_trip_ids';
  static const _keep = 20;

  /// Trip ids are per server, and since #90 each market has its own server
  /// (the host chosen from the markets list at sign-in): trip 301 in India and
  /// trip 301 in the USA are different trips. So the entry is the API host and
  /// the id; closing one market's receipt never closes the other's.
  static String _entry(String tripId) =>
      '${Uri.tryParse(AppConfig.baseUrl)?.host ?? ''}#$tripId';

  static Future<bool> contains(String tripId) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? const []).contains(_entry(tripId));
  }

  static Future<void> add(String? tripId) async {
    if (tripId == null || tripId.isEmpty) return;
    final entry = _entry(tripId);
    final prefs = await SharedPreferences.getInstance();
    final ids = [...?prefs.getStringList(_key)]..remove(entry);
    ids.add(entry);
    await prefs.setStringList(
      _key,
      ids.length > _keep ? ids.sublist(ids.length - _keep) : ids,
    );
  }
}

class RideNotifier extends Notifier<RideState> {
  /// Pending auto-dismiss of the "ride cancelled" overlay.
  ///
  /// Held so it can be cancelled on dispose. The two dismiss paths used bare
  /// `Future.delayed`, which cannot be cancelled: if the rider left the screen --
  /// or the provider was otherwise disposed -- within those three seconds, the
  /// callback still fired and wrote to a disposed notifier, which Riverpod throws
  /// on. Two cancellations in quick succession also left two timers racing to
  /// clear the same flag.
  Timer? _cancelledOverlayTimer;

  bool _disposed = false;

  /// Asks `/ride/active/` again after the server could not be reached.
  Timer? _recoveryRetry;
  int _recoveryAttempts = 0;
  static const _maxRecoveryAttempts = 6;

  void _retryRecovery() {
    if (_disposed || _recoveryAttempts >= _maxRecoveryAttempts) return;
    _recoveryAttempts++;
    _recoveryRetry?.cancel();
    _recoveryRetry = Timer(Duration(seconds: 2 * _recoveryAttempts), () {
      if (!_disposed) unawaited(loadInitialState());
    });
  }

  /// Drivers offered this search, per dispatch wave (`dispatch_progress`).
  /// Each wave offers only drivers not offered before in the same search, so
  /// the total asked is the sum. Keyed by wave so a repeated frame is not
  /// counted twice.
  final Map<int, int> _askedByWave = {};

  /// Bumped by every live change of the ride (a socket or push frame that
  /// moves the status, a new booking, a clear). A REST answer is applied only
  /// if no live change happened while it was in flight.
  ///
  /// The resume check (`GET /ride/active/`) used to be applied whenever it
  /// came back. Asked while the trip was `accepted`, it could land after the
  /// driver's cancel frame and put the rider back on "on the way" for a trip
  /// that no longer existed, with no socket left to correct it. The driver
  /// app had the same race on accept (driver PR #27).
  int _generation = 0;

  /// Trips this app has seen end by cancellation. A REST answer never brings
  /// one of these back.
  final Set<String> _cancelledTrips = {};

  static const _postAccept = {
    RideStatus.driverAccepted,
    RideStatus.driverArrived,
    RideStatus.rideStarted,
  };

  /// True (and logged) when a live change happened since [generation].
  bool _isStale(int generation, String what) {
    if (generation == _generation) return false;
    debugPrint(
      'RideNotifier: $what ignored -- the ride changed while it was in '
      'flight (status now ${state.status}).',
    );
    return true;
  }

  /// A search the server ended (nobody accepted: status cancelled by the
  /// system) learned after the fact -- by a refetch on resume, a push, or a
  /// restart. The rider is told on the search screen, with "Try again", never
  /// dropped silently on Home. False when this trip was not being searched.
  Future<bool> _endSearchedByServer(
    String tripId, {
    String? message,
    Map? trip,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final wasSearching =
        state.status == RideStatus.searchingDriver ||
        (tripId.isNotEmpty && prefs.getString(_searchingTripKey) == tripId);
    if (!wasSearching) return false;
    if (state.status != RideStatus.searchingDriver) {
      state = state.copyWith(
        status: RideStatus.searchingDriver,
        tripId: tripId,
      );
    }
    _restoreSearchedTrip(trip);
    await _clearActiveTripId();
    final text = (message ?? '').trim();
    failSearch(text.isEmpty ? kNoDriverMessage : text);
    return true;
  }

  /// Puts the searched trip's pickup, drop and class back on the state, so
  /// the restored "no drivers" notice can centre its map on the pickup and
  /// "Try again" can open the fares for the same trip.
  void _restoreSearchedTrip(Map? trip) {
    if (trip == null) return;
    final places = tripPlacesFrom([trip]);
    final cls = _requestedClassOf([trip]);
    state = state.copyWith(
      pickupLocation: places.pickup,
      dropLocation: places.drop,
      pickupAddress: places.pickup?.formattedAddress,
      destinationAddress: places.drop?.formattedAddress,
      vehicleType: cls,
    );
  }

  /// The trip ended by cancellation, learned from somewhere other than the
  /// live cancel frame (the trip socket's greeting, the FCM push).
  void _endByCancel(String tripId) {
    _cancelledTrips.add(tripId);
    _noticeCancel(tripId, null);
    _generation++;
    state = state.copyWith(
      status: RideStatus.cancelled,
      rawResponse: {...?state.rawResponse, 'status': 'cancel'},
    );
    _saveState();
  }

  /// Trips already told (or the rider's own cancel): said once only.
  final Set<String> _noticed = {};

  /// The rider is cancelling [tripId] themselves: nothing to tell them.
  void ownCancel(String tripId) => _noticed.add(tripId);

  /// Says who ended the ride. [hint] is the frame or trip record in hand; the
  /// trip record is then asked for the reason and any fee.
  void _noticeCancel(String tripId, Map? hint) {
    if (!_noticed.add(tripId)) return;
    final known = (hint?['cancelled_by']?.toString() ?? '').isNotEmpty;
    final first = cancelNoticeFrom(tripId, hint);
    if (known) {
      if (first == null) return;
      CancelNoticeState.instance.value = first;
    }
    unawaited(_readCancel(tripId, known ? null : first));
  }

  Future<void> _readCancel(String tripId, CancelNotice? fallback) async {
    Map? record;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      if (token != null && !_disposed) {
        final answer = await ref
            .read(rideServiceProvider)
            .getTripStatus(token, tripId);
        final data = answer?['data'];
        if (data is Map && data['cancelled_by'] != null) record = data;
      }
    } catch (e) {
      debugPrint('Cancel details lookup failed: $e');
    }
    final notice = record == null ? fallback : cancelNoticeFrom(tripId, record);
    final shown = CancelNoticeState.instance.value;
    if (fallback != null) {
      // Nothing shown yet: the record (or the bare fact) is the notice.
      if (notice != null) CancelNoticeState.instance.value = notice;
    } else if (record != null && shown?.tripId == tripId) {
      // Only refine what is still on screen; a closed notice stays closed.
      CancelNoticeState.instance.value = notice;
    }
  }

  /// The trip socket's greeting (`connection_established`) carries the
  /// committed `trip_status` from PostgreSQL, and for the rider the PIN. A
  /// frame sent while the socket was down (Android drops sockets in the
  /// background; the reconnect backs off up to 30 s) is lost, so this
  /// greeting is the socket's only record of a cancel in that gap. It used to
  /// be ignored outright.
  void _applyTripGreeting(Map<String, dynamic> data) {
    final frameTrip = data['trip_id']?.toString();
    if (frameTrip == null || frameTrip != state.tripId) return;
    final otp = data['otp']?.toString() ?? '';
    if (otp.isNotEmpty && _postAccept.contains(state.status)) {
      state = state.copyWith(rawResponse: {...?state.rawResponse, 'otp': otp});
    }
    final code = data['trip_status']?.toString();
    if (code == null) return;
    final mapped = rideStatusFromBackendCode(code);
    if (mapped == RideStatus.cancelled) {
      if (_postAccept.contains(state.status)) {
        _endByCancel(frameTrip);
      } else if (state.status == RideStatus.searchingDriver) {
        failSearch(kNoDriverMessage);
      }
      return;
    }
    // Only ever forward: a greeting never undoes a frame that already arrived.
    const order = [
      RideStatus.searchingDriver,
      RideStatus.driverAccepted,
      RideStatus.driverArrived,
      RideStatus.rideStarted,
    ];
    final now = order.indexOf(state.status);
    RideStatus? next;
    if (code == 'completed' && _postAccept.contains(state.status)) {
      next = RideStatus.rideCompleted;
    } else if (mapped != null && now >= 0 && order.indexOf(mapped) > now) {
      next = mapped;
    }
    if (next == null) return;
    _generation++;
    state = state.copyWith(status: next);
    _saveState();
  }

  @override
  RideState build() {
    final wsService = ref.watch(webSocketServiceProvider);
    final subscription = wsService.eventStream.listen((data) {
      updateFromWebSocket(data);
    });

    ref.onDispose(() {
      subscription.cancel();
      _cancelledOverlayTimer?.cancel();
      _recoveryRetry?.cancel();
      _disposed = true;
    });

    return const RideState();
  }

  /// Raises the cancelled overlay and schedules exactly one dismissal.
  void _showCancelledOverlayBriefly() {
    _cancelledOverlayTimer?.cancel();
    state = state.copyWith(showCancelledOverlay: true);
    _cancelledOverlayTimer = Timer(const Duration(seconds: 3), () {
      if (_disposed) return;
      state = state.copyWith(showCancelledOverlay: false);
    });
  }

  Future<void> loadInitialState() async {
    await _recover();
    // A definitive answer (not "server unreachable, asking again"): the quiet
    // ride notification now matches it (round 21: stuck on "Connecting...").
    if (!_disposed && _recoveryAttempts == 0) {
      ref.read(rideRecoveredProvider)(state);
    }
  }

  Future<void> _recover() async {
    // Implementation based on FLUTTER_STATE_RECOVERY.md app launch flow
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');

    if (token == null || token.isEmpty) {
      // No auth token, clear any saved state
      await _clearActiveTripId();
      return;
    }

    // A search that already ended is showing its "no driver, try again"
    // notice. The refetch on resume finds no trip (the server cancelled it)
    // and used to clear that notice, dropping the rider on Home with nothing
    // said. Leave it for the rider to act on.
    if (state.status == RideStatus.searchingDriver &&
        state.searchFailure != null) {
      return;
    }

    // A booking the server has not acknowledged yet has no trip to ask about;
    // /ride/active/ would answer "none" and wipe the search on screen.
    if (state.status == RideStatus.searchingDriver &&
        state.tripId == null &&
        prefs.getString(_searchingTripKey) == null) {
      return;
    }

    // Every answer below is applied only if nothing live happened meanwhile.
    final gen = _generation;

    // 1. Try to fetch active trip from backend
    try {
      final rideService = ref.read(rideServiceProvider);
      final activeTripResponse = await rideService.fetchActiveTrip(token);
      if (_isStale(gen, 'Active-trip answer')) return;
      if (activeTripResponse?['status'] == kActiveTripUnreachable) {
        _retryRecovery();
        return;
      }
      _recoveryAttempts = 0;

      // The trip the rider was searching for when the app closed. /ride/active/
      // also answers with the trip COMPLETED in the last hour, so a rider who
      // had just finished (and rated) the previous ride got that old trip back,
      // synced it away as "closed", and never looked at the search: straight to
      // Home with nothing said (trip 1461). The searched trip is asked about
      // first, below.
      final searchedId = prefs.getString(_searchingTripKey);
      final activeId = activeTripResponse?['data'] is Map
          ? (activeTripResponse!['data'] as Map)['id']?.toString()
          : null;
      final otherTripAnswered =
          searchedId != null && searchedId.isNotEmpty && activeId != searchedId;

      if (!otherTripAnswered &&
          activeTripResponse != null &&
          activeTripResponse['status'] == 'success' &&
          activeTripResponse['data'] != null) {
        // Active trip exists on backend
        final tripData = activeTripResponse['data'];
        final tripId = tripData['id']?.toString();

        if (tripId != null && tripId.isNotEmpty) {
          // Save trip ID locally
          await prefs.setString('active_trip_id', tripId);

          // Sync state directly from the active trip response
          // This avoids making additional API calls to trip-specific endpoints
          await syncStateFromActiveTripResponse(
            activeTripResponse,
            generation: gen,
          );
          return;
        }
      }

      // No active trip on backend - check local storage for stale trip ID
      final savedTripId = (searchedId != null && searchedId.isNotEmpty)
          ? searchedId
          : prefs.getString('active_trip_id');
      if (savedTripId != null && savedTripId.isNotEmpty) {
        // We have a locally saved trip ID but backend says no active trip
        // This could be stale data - try to fetch the trip details
        final tripStatus = await rideService.getTripStatus(token, savedTripId);
        if (_isStale(gen, 'Saved-trip answer')) return;

        final saved = tripStatus?['data'];
        // The app was closed while it searched (this process starts with no
        // state, so the marker written with the trip id says so) and the
        // search is over on the server: say so, never a silent Home.
        final wasSearching =
            state.status == RideStatus.searchingDriver ||
            prefs.getString(_searchingTripKey) == savedTripId;
        final savedCode = saved is Map ? saved['status']?.toString() : null;
        final searchEnded =
            savedCode != null &&
            (savedCode == 'cancelled' ||
                rideStatusFromBackendCode(savedCode) == null);
        if (wasSearching && searchEnded) {
          if (state.status != RideStatus.searchingDriver) {
            state = state.copyWith(
              status: RideStatus.searchingDriver,
              tripId: savedTripId,
            );
          }
          // 16 Nov ruling: the search ended while the app was away. Say so
          // ("No drivers nearby right now", Try again), never a silent Home.
          _restoreSearchedTrip(saved is Map ? saved : null);
          await _clearActiveTripId();
          failSearch(kNoDriverMessage);
        } else if (tripStatus != null &&
            tripStatus['status'] == 'success' &&
            tripStatus['data'] != null) {
          // Trip still exists, sync state using trip-specific endpoints
          await syncStateFromBackend(savedTripId, generation: gen);
        } else {
          // Trip doesn't exist or error - clear stale ID
          await _clearActiveTripId();
          await clearState();
        }
      } else {
        // No trip locally or on backend
        await _clearActiveTripId();
        await clearState();
      }
    } catch (e) {
      // Network error or other exception
      debugPrint('Error in loadInitialState: $e');

      // Fallback to local storage if available
      final savedTripId = prefs.getString('active_trip_id');
      if (_isStale(gen, 'Failed recovery')) return;
      if (savedTripId != null && savedTripId.isNotEmpty) {
        // Try to sync with backend (will handle errors in syncStateFromBackend)
        await syncStateFromBackend(savedTripId, generation: gen);
      } else {
        await _clearActiveTripId();
        await clearState();
      }
    }
  }

  Future<void> syncStateFromBackend(String tripId, {int? generation}) async {
    final gen = generation ?? _generation;
    state = state.copyWith(isSyncing: true);

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');

    if (token == null) {
      await clearState();
      state = state.copyWith(isSyncing: false);
      return;
    }

    final rideService = ref.read(rideServiceProvider);

    // Fetch in parallel
    final results = await Future.wait([
      rideService.getTripStatus(token, tripId),
      rideService.getTripDetails(token, tripId),
    ]);

    final statusData = results[0];
    final detailsData = results[1];

    if (_isStale(gen, 'Trip $tripId answer')) {
      state = state.copyWith(isSyncing: false);
      return;
    }

    if (statusData == null ||
        statusData['status'] == 'error' ||
        statusData['data'] == null) {
      await clearState();
      state = state.copyWith(isSyncing: false);
      return;
    }

    final String tripStatus = statusData['data']['status'] ?? '';

    if (tripStatus == 'cancelled') {
      if (await _endSearchedByServer(
        tripId,
        message: statusData['data']['cancellation_message']?.toString(),
        trip: statusData['data'] as Map?,
      )) {
        state = state.copyWith(isSyncing: false);
        return;
      }
      await clearState();
      _showCancelledOverlayBriefly();
      _noticeCancel(tripId, statusData['data'] as Map?);
      return;
    }
    final settled = isSettledCompletedTrip(statusData['data']);
    if (closedReceiptStaysClosed(statusData['data']) &&
        await ClosedReceipts.contains(tripId)) {
      await clearState();
      return;
    }

    // Paid already: the receipt (and tip), never the "payment pending" banner.
    final mapped = settled
        ? RideStatus.rideCompleted
        : rideStatusFromBackendCode(tripStatus);
    if (mapped == null) {
      // Do not silently keep the old status: that is how 'reached' produced a
      // blank screen for a rider with a driver waiting outside.
      debugPrint(
        'Unrecognised trip status from backend: "$tripStatus" -- '
        'rider state left at ${state.status}. This is a client/server '
        'status-vocabulary mismatch and should be reported.',
      );
    }
    final RideStatus newStatus = mapped ?? state.status;
    if (_cancelledTrips.contains(tripId) && newStatus != RideStatus.cancelled) {
      debugPrint('RideNotifier: trip $tripId was cancelled; not reviving it.');
      state = state.copyWith(isSyncing: false);
      return;
    }

    Map<String, dynamic> mergedResponse = Map<String, dynamic>.from(
      state.rawResponse ?? {},
    );
    if (detailsData != null && detailsData['data'] != null) {
      final dData = detailsData['data'];
      if (dData['driver_name'] != null)
        mergedResponse['driver_name'] = dData['driver_name'];
      if (dData['vehicle_info'] != null)
        mergedResponse['vehicle_info'] = dData['vehicle_info'];
      if (dData['otp'] != null) mergedResponse['otp'] = dData['otp'];
      if (dData['driver_rating'] != null)
        mergedResponse['driver_rating'] = dData['driver_rating'];
      if (dData['driver_info'] is Map) {
        mergedResponse['driver_info'] = dData['driver_info'];
      }
    }
    _mergeMoney(mergedResponse, statusData['data']);
    final places = tripPlacesFrom([statusData['data'], detailsData?['data']]);
    final requestedClass = _requestedClassOf([
      statusData['data'],
      detailsData?['data'],
    ]);

    state = state.copyWith(
      // The class the rider asked for, so a restored search still reads
      // "Finding a Sedan driver".
      vehicleType: requestedClass,
      pickupLocation: places.pickup,
      dropLocation: places.drop,
      pickupAddress: places.pickup?.formattedAddress,
      destinationAddress: places.drop?.formattedAddress,
      // The trip id arrives as this method's parameter and used to be dropped
      // here. _saveActiveTripId() only keeps 'active_trip_id' when
      // state.tripId is set, so recovering a ride deleted the very pointer it
      // had just recovered from -- and LifecycleObserver then had nothing to
      // re-persist when the app was backgrounded. A rider whose app was killed
      // mid-ride lost the ride on the next offline start.
      tripId: tripId,
      status: newStatus,
      rawResponse: mergedResponse,
      isSyncing: false,
    );
    _saveState();
  }

  /// Syncs state directly from the /ride/active/ endpoint response
  /// This avoids making additional API calls to trip-specific endpoints
  Future<void> syncStateFromActiveTripResponse(
    Map<String, dynamic> activeTripResponse, {
    int? generation,
  }) async {
    if (generation != null && _isStale(generation, 'Active-trip answer')) {
      return;
    }
    state = state.copyWith(isSyncing: true);

    if (activeTripResponse['status'] != 'success' ||
        activeTripResponse['data'] == null) {
      await clearState();
      state = state.copyWith(isSyncing: false);
      return;
    }

    final tripData = activeTripResponse['data'];
    final String tripId = tripData['id']?.toString() ?? '';
    final String tripStatus = tripData['status'] ?? '';

    if (tripStatus == 'cancelled') {
      if (await _endSearchedByServer(
        tripId,
        message: tripData['cancellation_message']?.toString(),
        trip: tripData as Map?,
      )) {
        state = state.copyWith(isSyncing: false);
        return;
      }
      await clearState();
      _showCancelledOverlayBriefly();
      _noticeCancel(tripId, tripData);
      return;
    }
    final settled = isSettledCompletedTrip(tripData);
    if (closedReceiptStaysClosed(tripData) &&
        await ClosedReceipts.contains(tripId)) {
      await clearState();
      return;
    }
    // Backend #181: `is_active: false` is the server saying this trip is not
    // in progress. Only a completed trip is kept (the receipt recovery,
    // `recovery: recently_completed`); anything else is never shown live.
    if (tripData['is_active'] == false && tripStatus != 'completed') {
      await clearState();
      return;
    }

    final mapped = settled
        ? RideStatus.rideCompleted
        : rideStatusFromBackendCode(tripStatus);
    if (mapped == null) {
      // Do not silently keep the old status: that is how 'reached' produced a
      // blank screen for a rider with a driver waiting outside.
      debugPrint(
        'Unrecognised trip status from backend: "$tripStatus" -- '
        'rider state left at ${state.status}. This is a client/server '
        'status-vocabulary mismatch and should be reported.',
      );
    }
    final RideStatus newStatus = mapped ?? state.status;
    if (_cancelledTrips.contains(tripId) && newStatus != RideStatus.cancelled) {
      debugPrint('RideNotifier: trip $tripId was cancelled; not reviving it.');
      state = state.copyWith(isSyncing: false);
      return;
    }

    Map<String, dynamic> mergedResponse = Map<String, dynamic>.from(
      state.rawResponse ?? {},
    );
    mergedResponse['id'] = tripId;
    if (tripData['driver_name'] != null)
      mergedResponse['driver_name'] = tripData['driver_name'];
    if (tripData['vehicle_info'] != null)
      mergedResponse['vehicle_info'] = tripData['vehicle_info'];
    if (tripData['otp'] != null) mergedResponse['otp'] = tripData['otp'];
    if (tripData['driver_rating'] != null)
      mergedResponse['driver_rating'] = tripData['driver_rating'];
    if (tripData['driver_info'] is Map) {
      mergedResponse['driver_info'] = tripData['driver_info'];
    }
    _mergeMoney(mergedResponse, tripData);
    // /ride/active/ carries no driver rating (the trip details endpoint
    // does), so a restored trip lost it from the driver card. Ask for it.
    final hasDriver =
        newStatus == RideStatus.driverAccepted ||
        newStatus == RideStatus.driverArrived ||
        newStatus == RideStatus.rideStarted;
    if (hasDriver &&
        mergedResponse['driver_rating'] == null &&
        mergedResponse['driver_info'] == null &&
        tripId.isNotEmpty) {
      final rating = await _driverRatingFor(tripId);
      if (generation != null && _isStale(generation, 'Driver rating')) {
        state = state.copyWith(isSyncing: false);
        return;
      }
      if (rating != null) mergedResponse['driver_rating'] = rating;
    }
    final places = tripPlacesFrom([tripData]);
    final requestedClass = _requestedClassOf([tripData]);

    state = state.copyWith(
      // The class the rider asked for, so a restored search still reads
      // "Finding a Sedan driver".
      vehicleType: requestedClass,
      pickupLocation: places.pickup,
      dropLocation: places.drop,
      pickupAddress: places.pickup?.formattedAddress,
      destinationAddress: places.drop?.formattedAddress,
      // Same defect as syncStateFromBackend: tripId was parsed into a local,
      // put into rawResponse['id'], and never placed in the state the rest of
      // the app reads. RideNavigationHandler and LifecycleObserver both read
      // state.tripId directly.
      tripId: tripId,
      status: newStatus,
      rawResponse: mergedResponse,
      isSyncing: false,
    );
    _saveState();
  }

  /// `requested_vehicle_type` of the first payload that has one.
  static String? _requestedClassOf(Iterable<dynamic> payloads) {
    for (final p in payloads) {
      final v = p is Map ? p['requested_vehicle_type']?.toString() : null;
      if (v != null && v.isNotEmpty) return v;
    }
    return null;
  }

  /// The driver's rating from the trip details; null when it cannot be read.
  Future<dynamic> _driverRatingFor(String tripId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      if (token == null || token.isEmpty) return null;
      final details = await ref
          .read(rideServiceProvider)
          .getTripDetails(token, tripId);
      final data = details?['data'];
      return data is Map ? data['driver_rating'] : null;
    } catch (e) {
      debugPrint('Driver rating lookup failed: $e');
      return null;
    }
  }

  /// The trip's money fields, from a recovery answer. Recovery kept only the
  /// driver details, so a completed trip recovered after a restart showed a
  /// receipt of ₹0 (QA, 2026-11-06): the fare was in the payload all along.
  static const _moneyKeys = [
    'final_fare',
    'estimated_fare',
    'rider_payable',
    'promo_discount',
    'promo_code',
    'currency',
    'timezone',
    'payment_status',
    // How it was paid: a reopened receipt must know a card trip from cash.
    'payment_method',
    'card_held',
    // The on-trip arrival line ("Arriving about HH:MM").
    'started_at',
    'estimated_duration_min',
    // Booked for someone else: "Riding: <name>".
    'passenger_name',
    'passenger',
  ];

  static void _mergeMoney(Map<String, dynamic> into, dynamic trip) {
    if (trip is! Map) return;
    for (final k in _moneyKeys) {
      if (trip[k] != null) into[k] = trip[k];
    }
  }

  void _saveState() {
    _saveActiveTripId();
  }

  /// Preference writes run one after another. They were fired un-awaited
  /// and could interleave, so the "searching" marker of a new booking could be
  /// removed by an older write that finished later.
  Future<void> _writes = Future<void>.value();

  Future<void> _saveActiveTripId() {
    // Read the state before the first await: the container can be gone by the
    // time the preferences answer.
    final tripId = state.tripId;
    final hasTrip = tripId != null && tripId.isNotEmpty;
    final keepActive = state.isActiveRide && hasTrip;
    final searching = state.status == RideStatus.searchingDriver && hasTrip;
    return _writes = _writes.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      if (keepActive) {
        await prefs.setString('active_trip_id', tripId);
      } else {
        await prefs.remove('active_trip_id');
      }
      if (searching) {
        await prefs.setString(_searchingTripKey, tripId);
      } else {
        await prefs.remove(_searchingTripKey);
      }
    });
  }

  /// The trip id the rider was searching for; set only while searching.
  static const _searchingTripKey = 'searching_trip_id';

  Future<void> _clearActiveTripId() {
    return _writes = _writes.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('active_trip_id');
      await prefs.remove(_searchingTripKey);
    });
  }

  void setSearching({
    PlaceDetails? pickup,
    PlaceDetails? drop,
    String? vehicleType,
    String? distance,
    String? duration,
    String? passengerName,
  }) {
    CancelNoticeState.instance.clear();
    _askedByWave.clear();
    _generation++;
    state = state.copyWith(
      status: RideStatus.searchingDriver,
      pickupLocation: pickup,
      dropLocation: drop,
      pickupAddress: pickup?.name,
      destinationAddress: drop?.name,
      vehicleType: vehicleType,
      distance: distance,
      duration: duration,
      rawResponse: {'passenger_name': ?passengerName},
      clearSearchFailure: true,
      clearTripId: true,
    );
    _saveState();
  }

  /// Ends the search with [message]. The status stays `searchingDriver` so
  /// the search screen, not the global navigator, owns what happens next.
  void failSearch(String message) {
    if (state.status != RideStatus.searchingDriver) return;
    // One notice per search: a second socket frame, the REST check and the
    // deadline can all say "no driver"; only the first is kept (setSearching
    // clears it for the next search).
    if (state.searchFailure != null) return;
    state = state.copyWith(
      searchFailure: message,
      searchFailureKind: _searchFailureKindOf(message),
      clearTripId: true,
    );
    _saveState();
  }

  /// What the search screen calls when the server has been quiet too long.
  ///
  /// The answer comes from the REST API, which does not depend on a socket
  /// frame arriving. A trip a driver took is recovered; a cancelled one ends
  /// the search; [giveUp] (the hard client deadline) cancels a trip that is
  /// still unanswered. A network failure ends the search only on [giveUp].
  Future<void> verifySearch({bool giveUp = false}) async {
    if (state.status != RideStatus.searchingDriver ||
        state.searchFailure != null) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token') ?? '';
    final rideService = ref.read(rideServiceProvider);
    final tripId = state.tripId;

    if (tripId == null) {
      // Never acknowledged. Did the trip get made anyway?
      final active = token.isEmpty
          ? null
          : await rideService.fetchActiveTrip(token);
      final data = active?['status'] == 'success' ? active!['data'] : null;
      if (data is Map && data['status'] != 'completed') {
        await syncStateFromActiveTripResponse(active!);
        return;
      }
      ref.read(webSocketServiceProvider).abandonRideRequest();
      failSearch(kSearchUnreachableMessage);
      return;
    }

    final trip = token.isEmpty
        ? null
        : await rideService.getTripStatus(token, tripId);
    final tripData = trip != null && trip['status'] == 'success'
        ? trip['data']
        : null;
    final code = tripData is Map ? tripData['status']?.toString() : null;
    if (code == null) {
      if (giveUp) failSearch(kSearchUnreachableMessage);
      return;
    }
    if (code == 'cancelled') {
      failSearch(kNoDriverMessage);
    } else if (code == 'requested') {
      if (!giveUp) return; // The server's own deadline still applies.
      await rideService.cancelTrip(token, tripId, reason: 'too_long');
      failSearch(kNoDriverMessage);
    } else {
      // A driver took it and the frame was lost.
      await syncStateFromBackend(tripId);
    }
  }

  Future<void> _cancelQuietly(String tripId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token') ?? '';
      if (token.isEmpty) return;
      await ref.read(rideServiceProvider).cancelTrip(token, tripId);
    } catch (e) {
      debugPrint('Could not cancel stranded trip $tripId: $e');
    }
  }

  void updateFromWebSocket(Map<String, dynamic> data) {
    final type = data['type'];
    final status = data['status'];

    // The booking was refused because the city is paused or not live. Say so,
    // and leave the "searching" screen: no trip exists to wait for.
    if (type == 'error' && isBookingRefusalCode(data['code']?.toString())) {
      BookingRefusalState.instance.report(
        data['code'].toString(),
        pickup: state.pickupLocation?.latLng,
      );
      unawaited(clearState());
      return;
    }

    // An unpaid trip blocks booking (17 Dec): the server's sentence and one
    // "Pay ₹X now" (checkout in India, the saved card in the US).
    if (isUnpaidLastTripFrame(data)) {
      BookingRefusalState.instance.reportUnpaid(
        unpaidRefusal(data, message: unpaidLastTripMessage(data)),
      );
      unawaited(clearState());
      return;
    }

    // Cash is not available for this account. Neutral message, and back out of
    // the "searching" screen.
    if (type == 'error' && data['code']?.toString() == kCashNotAvailable) {
      BookingRefusalState.instance.reportMessage(
        kCashNotAvailable,
        kCashNotAvailableAtBookingMessage,
      );
      unawaited(clearState());
      return;
    }

    // The code the rider applied stopped applying between the preview and the
    // booking. Booking without it would charge more than they were shown, so
    // the server refused; say why and let them re-quote.
    if (type == 'error' && isPromoRefusalCode(data['code']?.toString())) {
      PromoSelection.instance.clear();
      BookingRefusalState.instance.reportMessage(
        data['code'].toString(),
        promoBookingRefusalMessage(data['code']?.toString()),
      );
      unawaited(clearState());
      return;
    }

    // The quote on the ticket expired, or the pickup, drop or class moved off
    // it. The server booked nothing and sent a fresh quote: hand it to the
    // ticket (MapProvider shows it, the search screen goes back to it) and
    // leave the search. Never book silently at a different fare.
    if (isQuoteExpiredFrame(data)) {
      QuoteLockState.instance.reportFrame(data, vehicleType: state.vehicleType);
      unawaited(clearState());
      return;
    }

    // A search that ended without a driver. Said on the search screen, with
    // "Try again"; it used to be dropped, so the screen waited forever.
    if (state.status == RideStatus.searchingDriver) {
      final failure = searchFailureFor(data);
      if (failure != null) {
        // A search that could not start leaves a `requested` trip behind
        // until its deadline. Cancel it, so "Try again" is the only booking.
        final stranded = data['trip_id']?.toString();
        if (type == 'dispatch_failed' && stranded != null) {
          unawaited(_cancelQuietly(stranded));
        }
        failSearch(failure);
        return;
      }
    }

    // The driver confirmed the cash. The payment screen used to keep asking
    // the rider to pay -- offering the wallet for a ride already paid in cash
    // (product phase 1 emulator run, trip 118). Mark it, and let that screen
    // move on to rating.
    if (type == 'cash_payment_confirmed') {
      final merged = Map<String, dynamic>.from(state.rawResponse ?? {})
        ..['cash_confirmed'] = true
        ..['payment_status'] = 'completed';
      state = state.copyWith(rawResponse: merged);
      return;
    }

    // The server's ETA for the trip (at most every 15 s).
    if (TripEtaStore.instance.applyFrame(data)) return;

    if (type == 'driver_location_update' || type == 'location_update') {
      final lat = data['lat'] ?? data['latitude'];
      final lng = data['lng'] ?? data['longitude'];
      if (lat != null && lng != null) {
        state = state.copyWith(
          driverLocation: LatLng(
            double.parse(lat.toString()),
            double.parse(lng.toString()),
          ),
        );
        _saveState();
      }
      return;
    }

    // Search progress: how many drivers have been asked so far. Kept as
    // `drivers_asked` on the response for the Finding screen.
    if (type == 'dispatch_progress') {
      if (state.status != RideStatus.searchingDriver) return;
      final frameTrip = data['trip_id']?.toString();
      if (frameTrip != null &&
          state.tripId != null &&
          frameTrip != state.tripId) {
        return; // A frame from an earlier search.
      }
      final wave = (data['wave'] is num) ? (data['wave'] as num).toInt() : 0;
      final n = (data['drivers_notified'] is num)
          ? (data['drivers_notified'] as num).toInt()
          : 0;
      _askedByWave[wave] = n < 0 ? 0 : n;
      final asked = _askedByWave.values.fold<int>(0, (a, b) => a + b);
      state = state.copyWith(
        tripId: state.tripId ?? frameTrip,
        rawResponse: {...?state.rawResponse, 'drivers_asked': asked},
      );
      _saveState();
      return;
    }

    // The trip socket's greeting: the committed status after a (re)connect.
    if (type == 'connection_established') {
      _applyTripGreeting(data);
      return;
    }

    // The FCM push for a cancelled trip (consumers.py and views.py send
    // `type: ride_cancelled`). It used to match nothing below and was
    // dropped, so a rider whose socket missed the cancel frame stayed on
    // "on the way". Only after accept: a search that ends is told on the
    // search screen by its own frames.
    if (type == 'ride_cancelled') {
      final t = data['trip_id']?.toString();
      if (t != null &&
          t == state.tripId &&
          _postAccept.contains(state.status)) {
        _endByCancel(t);
      } else if (t != null &&
          t == state.tripId &&
          state.status == RideStatus.searchingDriver &&
          state.searchFailure == null) {
        // The booking socket was asleep (app in the background, phone
        // locked) when the server ended the search: the push says so.
        unawaited(_endSearchedByServer(t));
      }
      return;
    }

    // A status frame for another trip (a late frame from an earlier ride)
    // must not end or move this one.
    final frameTrip = data['trip_id']?.toString();
    if ((type == 'trip_update' || type == 'trip_status_update') &&
        frameTrip != null &&
        state.tripId != null &&
        frameTrip != state.tripId &&
        _postAccept.contains(state.status)) {
      debugPrint(
        'RideNotifier: $type for trip $frameTrip ignored; '
        'the ride is trip ${state.tripId}.',
      );
      return;
    }

    RideStatus newStatus = state.status;

    // Strict event -> state mapping
    if (type == 'trip_created' || type == 'drivers_notified') {
      // Prevent reverting to searching if a driver has already accepted
      if (state.status == RideStatus.none ||
          state.status == RideStatus.searchingDriver) {
        newStatus = RideStatus.searchingDriver;
      }
    } else if (type == 'trip_update' || type == 'trip_status_update') {
      if (status == 'accept') {
        newStatus = RideStatus.driverAccepted;
      } else if (status == 'reached') {
        newStatus = RideStatus.driverArrived;
      } else if (status == 'start') {
        newStatus = RideStatus.rideStarted;
      } else if (status == 'complete' || status == 'completed') {
        newStatus = RideStatus.rideCompleted;
      } else if (status == 'cancel' || status == 'cancelled') {
        // The sockets send the action name ('cancel'); accept the status
        // code too, so a sender that uses it is not silently dropped.
        newStatus = RideStatus.cancelled;
      }
    }

    LatLng? driverLoc = state.driverLocation;
    final initLat = data['driver_lat'] ?? data['latitude'];
    final initLng = data['driver_lng'] ?? data['longitude'];
    if (initLat != null && initLng != null) {
      driverLoc = LatLng(
        double.parse(initLat.toString()),
        double.parse(initLng.toString()),
      );
    }

    String? tripId = state.tripId;
    bool shouldConnectTrip = false;

    // Check if we should connect to the trip websocket now
    if (newStatus == RideStatus.driverAccepted &&
        state.status == RideStatus.searchingDriver) {
      shouldConnectTrip = true;
    }

    if (data['trip_id'] != null) {
      final newTripId = data['trip_id'].toString();
      if (tripId != newTripId) {
        tripId = newTripId;
        if (newStatus != RideStatus.searchingDriver &&
            newStatus != RideStatus.none) {
          shouldConnectTrip = true;
        }
      }
    }

    Map<String, dynamic> mergedResponse = Map<String, dynamic>.from(
      state.rawResponse ?? {},
    );
    if (type != 'connection_established' &&
        type != 'driver_location_update' &&
        type != 'location_update') {
      // Keys that should not be overwritten once set (only come with accept events)
      const protectedKeys = {
        'driver_info',
        'vehicle_info',
        'otp',
        'driver_name',
        'vehicle_number',
      };
      data.forEach((key, value) {
        // Don't let non-accept events erase protected driver/vehicle details
        if (protectedKeys.contains(key) &&
            mergedResponse.containsKey(key) &&
            (value == null || (value is String && value.isEmpty))) {
          return;
        }
        mergedResponse[key] = value;
      });
    }

    if (newStatus != state.status) _generation++;
    if (newStatus == RideStatus.cancelled && tripId != null) {
      _cancelledTrips.add(tripId);
      if (_postAccept.contains(state.status)) _noticeCancel(tripId, data);
    }
    state = state.copyWith(
      status: newStatus,
      rawResponse: mergedResponse,
      driverLocation: driverLoc,
      tripId: tripId,
    );
    _saveState();

    if (shouldConnectTrip &&
        tripId != null &&
        newStatus != RideStatus.searchingDriver) {
      SharedPreferences.getInstance().then((prefs) {
        final token = prefs.getString('access_token');
        if (token != null) {
          ref
              .read(webSocketServiceProvider)
              .connectToTrip(token, int.parse(tripId!));
        }
      });
    }

    // A driver is on the way and we have no OTP. Go and ask for it.
    //
    // The OTP is pushed once, on accept, to the trip group and to the rider's
    // personal group. That push is best-effort: channels_redis drops to a channel
    // whose queue is full and group_send swallows it per channel, so a client that
    // was not draining at that instant simply never sees the frame. Measured on an
    // isolated load stack: at 50 concurrent rides 6 of 50 riders received the OTP
    // on neither socket. At 100 rides in batches of 25, 2 did not.
    //
    // Without this, that rider stares at "----" where their OTP should be, with a
    // driver waiting outside, and nothing in the app ever tries again -- the
    // existing sync only runs on startup or resume, so the fix was to background
    // the app and reopen it. `syncStateFromBackend` already fetches trip details
    // and merges the OTP; it just was never called for this reason.
    //
    // Cheap and bounded: one extra request, only when a rider reaches a state that
    // should have an OTP and does not.
    const needsOtp = {RideStatus.driverAccepted, RideStatus.driverArrived};
    final haveOtp = (mergedResponse['otp']?.toString() ?? '').isNotEmpty;
    if (tripId != null && needsOtp.contains(newStatus) && !haveOtp) {
      debugPrint(
        'OTP missing after a $status push for trip $tripId -- refetching. '
        'The push is best-effort; this is the documented pull fallback.',
      );
      syncStateFromBackend(tripId);
    }
  }

  // Explicit methods for payment and rating transition
  void setPaymentPending() {
    state = state.copyWith(status: RideStatus.paymentPending);
    _saveState();
  }

  void setRated() {
    state = state.copyWith(status: RideStatus.rated);
    _saveState();
  }

  Future<void> updateFromNotification(Map<String, dynamic> payload) async {
    final action = payload['action'] ?? payload['type'];
    if (action != null) {
      updateFromWebSocket(payload);

      final tripIdStr = payload['trip_id']?.toString() ?? state.tripId;
      if (tripIdStr != null && state.isActiveRide) {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('access_token');
        if (token != null) {
          ref
              .read(webSocketServiceProvider)
              .connectToTrip(token, int.parse(tripIdStr));
        }
      }
    }
  }

  /// Clears ride state and the persisted active-trip pointer.
  ///
  /// Returns a Future so callers can await the *durable* part. It used to be
  /// `void` while firing two un-awaited SharedPreferences writes, so a caller had
  /// no way to know when 'active_trip_id' was actually gone -- and the two writes
  /// raced each other. A cancel or completion followed closely by the app being
  /// killed could leave the finished trip's id on disk.
  Future<void> clearState() async {
    _generation++;
    TripEtaStore.instance.clear();
    state = const RideState();
    // One write, not two racing ones: _saveState() would remove the key anyway
    // for an empty state, but being explicit here is what callers depend on.
    await _clearActiveTripId();
  }
}
