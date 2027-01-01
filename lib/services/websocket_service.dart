import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/app_config.dart';
import 'api_service.dart';
import 'ws_ticket.dart';

final webSocketServiceProvider = Provider<WebSocketService>((ref) {
  return WebSocketService();
});

class WebSocketService {
  WebSocketService({
    @visibleForTesting Future<Uri> Function(String url)? uriResolver,
    @visibleForTesting WebSocketChannel Function(Uri uri)? channelFactory,
  }) : _uriResolver = uriResolver ?? ticketedWsUri,
       _channelFactory = channelFactory ?? WebSocketChannel.connect;

  final Future<Uri> Function(String url) _uriResolver;
  final WebSocketChannel Function(Uri uri) _channelFactory;

  /// Bumped by every ride-socket connect; a connect that was overtaken while
  /// it awaited its ticket drops out instead of opening a second socket.
  int _rideConnectGen = 0;

  WebSocketChannel? _rideChannel;
  WebSocketChannel? _tripChannel;
  StreamSubscription? _rideSubscription;
  StreamSubscription? _tripSubscription;

  final _rideEventController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get eventStream => _rideEventController.stream;

  Map<String, dynamic>? _lastRideRequestPayload;

  Timer? _rideReconnectTimer;
  Timer? _tripReconnectTimer;
  bool _isIntentionalDisconnect = false;
  bool _tripActive = false;

  // Connection tracking
  String? _activeTripWsUrl;
  bool _isConnectingTrip = false;
  int _tripReconnectAttempts = 0;

  /// True while the trip socket is open (ready, or a frame arrived).
  bool _tripOpen = false;

  /// The ride-request frame the booking socket sends. `promo_code` is present
  /// only when the rider applied a code, so a booking without one is the frame
  /// the app has always sent.
  @visibleForTesting
  static Map<String, dynamic> buildRideRequestPayload({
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
    String? clientRequestId,
    String? quoteId,
    int? cardHoldId,
    String? passengerName,
    String? passengerPhone,
  }) => {
    'action': 'request',
    'type': 'ride_request',
    'pickup_lat': pickupLat,
    'pickup_lng': pickupLng,
    'destination_lat': destinationLat,
    'destination_lng': destinationLng,
    'pickup_address': pickupAddress,
    'destination_address': destinationAddress,
    'distance_km': distanceKm,
    'duration_min': durationMin,
    'vehicle_type': vehicleType,
    'payment_method': paymentMethod,
    if (promoCode != null && promoCode.isNotEmpty) 'promo_code': promoCode,
    if (clientRequestId != null) 'client_request_id': clientRequestId,
    // The quote shown on the ticket: the server books at exactly its fare,
    // or refuses with QUOTE_EXPIRED and a fresh one (quote_lock.dart).
    if (quoteId != null && quoteId.isNotEmpty) 'quote_id': quoteId,
    // USA: the card held for this fare in Stripe's sheet (card_hold_service.dart).
    if (cardHoldId != null) 'card_hold_id': cardHoldId,
    // Booked for someone else; both are left out when the rider is riding.
    if (passengerName != null && passengerName.isNotEmpty)
      'passenger_name': passengerName,
    if (passengerPhone != null && passengerPhone.isNotEmpty)
      'passenger_phone': passengerPhone,
  };

  /// Frames after which the booking must not be sent again on a reconnect:
  /// the server has answered it. Resending a request the server already
  /// cancelled (nobody accepted) would book a ride the rider gave up on.
  static const _answeredTypes = {
    'trip_created',
    'error',
    'dispatch_failed',
    'current_trip',
  };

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
    debugPrint("WebSocketService: requestRide invoked.");
    _isIntentionalDisconnect = false;
    _tripActive = false;
    final wsUrl = '${AppConfig.rideRequestWs}?token=$token';

    // Every booking attempt is a new request with its own idempotency key.
    // This used to skip the request when a channel from an earlier booking
    // was still open, so a second "Request ride" (after a cancel or a failed
    // search) silently sent nothing and the rider watched "Finding your
    // ride" forever (PRODUCT_AUDIT §2). The key makes a reconnect resend of
    // THIS request safe: the server answers it with the trip it already made.
    _lastRideRequestPayload = buildRideRequestPayload(
      pickupLat: pickupLat,
      pickupLng: pickupLng,
      destinationLat: destinationLat,
      destinationLng: destinationLng,
      distanceKm: distanceKm,
      durationMin: durationMin,
      vehicleType: vehicleType,
      pickupAddress: pickupAddress,
      destinationAddress: destinationAddress,
      paymentMethod: paymentMethod,
      promoCode: promoCode,
      clientRequestId: const Uuid().v4(),
      quoteId: quoteId,
      cardHoldId: cardHoldId,
      passengerName: passengerName,
      passengerPhone: passengerPhone,
    );

    debugPrint("WebSocketService: Payload prepared. Connecting to ride WS.");
    _connectRideChannel(wsUrl);
  }

  void connectToTrip(String token, int tripId) {
    _isIntentionalDisconnect = false;
    _tripActive = true;
    final wsUrl = '${AppConfig.tripWs(tripId)}?token=$token';

    // Prevent redundant connection attempts to the SAME URL
    // Also check if we are ALREADY scheduled to reconnect to this URL
    if (_activeTripWsUrl == wsUrl) {
      if (_tripChannel != null || _isConnectingTrip) {
        debugPrint(
          "WebSocketService: Already connected or connecting to trip WS: $tripId",
        );
        return;
      }
      if (_tripReconnectTimer != null && _tripReconnectTimer!.isActive) {
        debugPrint(
          "WebSocketService: Reconnection already scheduled for trip WS: $tripId. Respecting backoff.",
        );
        return;
      }
    }

    debugPrint(
      "WebSocketService: connectToTrip invoked for trip: $tripId. URL: ${redactWsToken(wsUrl)}",
    );

    // Close the ride request channel since we have a trip now
    _rideReconnectTimer?.cancel();
    _tripReconnectTimer?.cancel(); // Cancel any pending trip logic/reconnects
    _rideSubscription?.cancel();
    _rideSubscription = null;
    _rideChannel?.sink.close();
    _rideChannel = null;
    _lastRideRequestPayload = null;

    _connectTripChannel(wsUrl);
  }

  Future<void> _connectRideChannel(String wsUrl) async {
    debugPrint("WebSocketService: _connectRideChannel executing...");
    // The token never goes in the address: a 30 s single-use ticket does.
    final gen = ++_rideConnectGen;
    final uri = await _uriResolver(wsUrl);
    if (_isIntentionalDisconnect || gen != _rideConnectGen) return;
    try {
      // Drop the old channel's listener first, so its onDone cannot schedule
      // a reconnect that races this one.
      _rideReconnectTimer?.cancel();
      _rideSubscription?.cancel();
      _rideSubscription = null;
      _rideChannel?.sink.close();
      final channel = _channelFactory(uri);
      _rideChannel = channel;
      debugPrint("WebSocketService: WebSocketChannel initialized.");

      _rideSubscription = _rideChannel!.stream.listen(
        (data) {
          try {
            final Map<String, dynamic> decoded = jsonDecode(data);
            if (_answeredTypes.contains(decoded['type'])) {
              _lastRideRequestPayload = null;
            }
            _rideEventController.add(decoded);
          } catch (e) {
            debugPrint("Error parsing ride WS data: $e");
          }
        },
        onDone: () {
          debugPrint("Ride request WS closed");
          _scheduleRideReconnect(wsUrl);
        },
        onError: (err) {
          debugPrint("Ride request WS error: $err");
          _scheduleRideReconnect(wsUrl);
        },
      );

      channel.ready
          .then((_) {
            // Only the socket that is current sends, and once: a ready from a
            // superseded socket used to send the booking on the new one too,
            // so the payload went out twice per booking.
            if (_rideChannel != channel || _isIntentionalDisconnect) return;
            debugPrint("Ride WS Ready, sending payload");
            final payload = _lastRideRequestPayload;
            if (payload != null) {
              channel.sink.add(jsonEncode(payload));
            }
          })
          .catchError((error) {
            debugPrint("Ride WS failed to be ready: $error");
            // A refused upgrade is almost always an expired access token.
            _rideHandshakeFailed = true;
          });
    } catch (e) {
      debugPrint("Ride request WS connect error: $e");
      _scheduleRideReconnect(wsUrl);
    }
  }

  /// Stops a booking that has not been answered: the rider gave up waiting
  /// for the server to acknowledge it. Nothing is resent after this.
  void abandonRideRequest() {
    _lastRideRequestPayload = null;
    _rideReconnectTimer?.cancel();
    _rideSubscription?.cancel();
    _rideSubscription = null;
    _rideChannel?.sink.close();
    _rideChannel = null;
  }

  bool _rideHandshakeFailed = false;
  bool _tripHandshakeFailed = false;

  /// [url] with a freshly refreshed access token, or unchanged when the
  /// refresh fails. The sockets read the stored token, which may have expired.
  Future<String> _withRefreshedToken(String url) async {
    try {
      final fresh = await ApiService().refreshAccessToken();
      if (fresh == null || fresh.isEmpty) return url;
      return replaceWsToken(url, fresh);
    } catch (_) {
      return url;
    }
  }

  void _scheduleRideReconnect(String wsUrl) {
    if (_isIntentionalDisconnect || _tripActive) return;
    _rideReconnectTimer?.cancel();
    _rideReconnectTimer = Timer(const Duration(seconds: 5), () async {
      debugPrint("Reconnecting Ride request WS...");
      var url = wsUrl;
      if (_rideHandshakeFailed) {
        _rideHandshakeFailed = false;
        url = await _withRefreshedToken(url);
      }
      if (_isIntentionalDisconnect || _tripActive) return;
      _connectRideChannel(url);
    });
  }

  Future<void> _connectTripChannel(String wsUrl) async {
    debugPrint(
      "WebSocketService: _connectTripChannel starting for ${redactWsToken(wsUrl)}",
    );
    _isConnectingTrip = true;
    _tripOpen = false;
    _activeTripWsUrl = wsUrl;
    final uri = await ticketedWsUri(wsUrl);
    if (_isIntentionalDisconnect || _activeTripWsUrl != wsUrl) return;

    try {
      // Cancel old subscription first to prevent ghost onDone callbacks
      _tripSubscription?.cancel();
      _tripSubscription = null;
      _tripChannel?.sink.close();
      _tripChannel = WebSocketChannel.connect(uri);

      _tripSubscription = _tripChannel!.stream.listen(
        (data) {
          // On first successful message, we consider it "connected"
          _isConnectingTrip = false;
          _tripOpen = true;
          _tripReconnectAttempts = 0; // Reset backoff on success

          try {
            final Map<String, dynamic> decoded = jsonDecode(data);
            _rideEventController.add(decoded);
          } catch (e) {
            debugPrint("Error parsing trip WS data: $e");
          }
        },
        onDone: () {
          debugPrint(
            "Trip WS closed. URL: ${redactWsToken(wsUrl)}, Code: ${_tripChannel?.closeCode}, Reason: ${_tripChannel?.closeReason}",
          );
          _isConnectingTrip = false;
          _tripOpen = false;
          // Note: we KEEP _activeTripWsUrl to track what we are reconnecting to
          _scheduleTripReconnect(wsUrl);
        },
        onError: (err) {
          debugPrint(
            "Trip WS error: $err, Code: ${_tripChannel?.closeCode}, Reason: ${_tripChannel?.closeReason}",
          );
          _isConnectingTrip = false;
          _tripOpen = false;
          _scheduleTripReconnect(wsUrl);
        },
      );

      _tripChannel!.ready
          .then((_) {
            debugPrint("Trip WS Ready for ${redactWsToken(wsUrl)}");
            _isConnectingTrip = false;
            _tripOpen = true;
            _tripReconnectAttempts = 0;
          })
          .catchError((error) {
            debugPrint("Trip WS failed to be ready: $error");
            _tripHandshakeFailed = true;
            // onDone/onError will handle reconnection
          });
    } catch (e) {
      debugPrint("Trip WS connect error: $e");
      _isConnectingTrip = false;
      _scheduleTripReconnect(wsUrl);
    }
  }

  void _scheduleTripReconnect(String wsUrl) {
    if (_isIntentionalDisconnect) return;

    _tripReconnectTimer?.cancel();

    // Exponential backoff: 2, 4, 8, 16, max 30 seconds
    _tripReconnectAttempts++;
    final delaySeconds = (2 * _tripReconnectAttempts).clamp(2, 30);

    debugPrint(
      "Scheduling Trip WS reconnect in ${delaySeconds}s (Attempt: $_tripReconnectAttempts)",
    );

    _tripReconnectTimer = Timer(Duration(seconds: delaySeconds), () async {
      debugPrint("Reconnecting Trip WS...");
      var url = wsUrl;
      if (_tripHandshakeFailed) {
        _tripHandshakeFailed = false;
        url = await _withRefreshedToken(url);
      }
      if (_isIntentionalDisconnect) return;
      _connectTripChannel(url);
    });
  }

  /// Called when the app comes forward. Android drops sockets in the
  /// background and the reconnect backs off up to 30 s; a cancel sent in that
  /// gap is only learned from the greeting of the next connect, so make that
  /// connect now rather than after the backoff.
  void reconnectTripIfDown() {
    final url = _activeTripWsUrl;
    if (url == null || _isIntentionalDisconnect) return;
    if (_tripOpen || _isConnectingTrip) return;
    _tripReconnectTimer?.cancel();
    _tripReconnectAttempts = 0;
    _connectTripChannel(url);
  }

  void disconnectAll() {
    debugPrint("WebSocketService: Disconnecting all channels intentionally.");
    _isIntentionalDisconnect = true;
    _tripActive = false;
    _rideReconnectTimer?.cancel();
    _tripReconnectTimer?.cancel();
    _tripSubscription?.cancel();
    _tripSubscription = null;
    _rideSubscription?.cancel();
    _rideSubscription = null;
    _rideChannel?.sink.close();
    _tripChannel?.sink.close();
    _rideChannel = null;
    _tripChannel = null;
    _lastRideRequestPayload = null;
    _activeTripWsUrl = null;
    _isConnectingTrip = false;
    _tripOpen = false;
    _tripReconnectAttempts = 0;
  }
}

/// [url] with its `token` query value replaced by [token].
@visibleForTesting
String replaceWsToken(String url, String token) {
  final uri = Uri.parse(url);
  return uri
      .replace(queryParameters: {...uri.queryParameters, 'token': token})
      .toString();
}

/// [url] with the token value hidden, for logs.
String redactWsToken(String url) =>
    url.replaceAll(RegExp(r'token=[^&]*'), 'token=***');
