import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as ws_status;

import '../core/app_config.dart';
import 'ws_ticket.dart';

/// Connects to /ws/ride/trip/<id>/chat/?token=<jwt> and streams messages.
///
/// Companion to the backend ChatMessage model. Two surfaces:
///   * WebSocket for live messages (send + receive)
///   * REST history endpoint for paginated backfill on screen-open or
///     after a reconnect.
class ChatService {
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  final _controller = StreamController<Map<String, dynamic>>.broadcast();
  bool _intentionalDisconnect = false;

  /// True only while the socket is open; a send is refused otherwise.
  bool _connected = false;
  bool get isConnected => _connected;
  Timer? _reconnectTimer;
  int _attempts = 0;

  Stream<Map<String, dynamic>> get events => _controller.stream;

  Future<void> connect({required int tripId, required String token}) async {
    _intentionalDisconnect = false;
    // A 30 s single-use ticket in the address, never the token (16 Nov).
    final uri = await ticketedWsUri(
      '${AppConfig.wsBaseUrl}/ride/trip/$tripId/chat/?token=$token',
    );
    if (_intentionalDisconnect) return;
    try {
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;
      channel.ready
          .then((_) {
            if (_channel != channel || _intentionalDisconnect) return;
            _connected = true;
            // The screen marks the history read once there is a socket to say it on.
            _controller.add({'type': 'connected'});
          })
          .catchError((Object _) {});
      _sub = _channel!.stream.listen(
        (event) {
          try {
            final parsed = jsonDecode(event as String) as Map<String, dynamic>;
            _controller.add(parsed);
          } catch (e) {
            debugPrint('chat parse error: $e');
          }
        },
        onError: (err) {
          debugPrint('chat ws error: $err');
          _connected = false;
          _scheduleReconnect(tripId: tripId, token: token);
        },
        onDone: () {
          _connected = false;
          if (!_intentionalDisconnect) {
            _scheduleReconnect(tripId: tripId, token: token);
          }
        },
        cancelOnError: false,
      );
      _attempts = 0;
    } catch (e) {
      debugPrint('chat ws connect failed: $e');
      _scheduleReconnect(tripId: tripId, token: token);
    }
  }

  void _scheduleReconnect({required int tripId, required String token}) {
    _reconnectTimer?.cancel();
    _attempts += 1;
    final delay = Duration(seconds: _attempts.clamp(1, 8));
    _reconnectTimer = Timer(delay, () {
      if (!_intentionalDisconnect) {
        connect(tripId: tripId, token: token);
      }
    });
  }

  /// Sends [body]; false when there is no open connection to send on.
  bool send(String body, {String? clientId}) {
    if (_channel == null || !_connected) return false;
    _channel!.sink.add(
      jsonEncode({'action': 'send', 'body': body, 'client_id': ?clientId}),
    );
    return true;
  }

  /// "I am on the chat screen": while these arrive the server sends no push for
  /// this chat. Its presence lapses after 90 s without a frame.
  void ping() => _action('ping');

  /// The chat screen went to the background or was left.
  void away() => _action('away');

  void _action(String action) {
    if (_channel == null || !_connected) return;
    _channel!.sink.add(jsonEncode({'action': action}));
  }

  void markRead() {
    if (_channel == null || !_connected) return;
    _channel!.sink.add(jsonEncode({'action': 'read_all'}));
  }

  /// All pages of history, oldest first (50 a page): follows `next` so the
  /// newest messages are included. At most [maxPages] pages are read.
  Future<List<Map<String, dynamic>>> fetchHistory({
    required int tripId,
    required String token,
    int maxPages = 10,
  }) async {
    final out = <Map<String, dynamic>>[];
    Uri? uri = Uri.parse('${AppConfig.baseUrl}/ride/trip/$tripId/chat/');
    for (var page = 0; uri != null && page < maxPages; page++) {
      final resp = await http
          .get(uri, headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) break;
      final body = jsonDecode(resp.body);
      out.addAll(parseHistory(body));
      uri = nextPageOf(body);
    }
    return out;
  }

  /// The `next` page address of a paginated history answer, if any.
  static Uri? nextPageOf(Object? body) {
    final data = body is Map ? body['data'] : null;
    final next = data is Map
        ? data['next']
        : (body is Map ? body['next'] : null);
    return next is String && next.isNotEmpty ? Uri.tryParse(next) : null;
  }

  /// The history envelope is `{data: {results: [...]}}` (paginated, oldest
  /// first); older shapes (`results` or `data` as a list) are still read.
  static List<Map<String, dynamic>> parseHistory(Object? body) {
    Object? raw = body;
    if (raw is Map) raw = raw['data'] ?? raw['results'];
    if (raw is Map) raw = raw['results'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }
    return const [];
  }

  /// The other side's unread count; 0 when it cannot be read.
  Future<int> fetchUnread({required int tripId, required String token}) async {
    try {
      final uri = Uri.parse(
        '${AppConfig.baseUrl}/ride/trip/$tripId/chat/unread/',
      );
      final resp = await http
          .get(uri, headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) return 0;
      final body = jsonDecode(resp.body);
      final data = body is Map ? body['data'] : null;
      final n = data is Map ? data['unread'] : null;
      return n is num ? n.toInt() : int.tryParse('$n') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  void disconnect() {
    _intentionalDisconnect = true;
    _connected = false;
    _reconnectTimer?.cancel();
    _sub?.cancel();
    _channel?.sink.close(ws_status.normalClosure);
    _channel = null;
  }

  void dispose() {
    disconnect();
    _controller.close();
  }
}
