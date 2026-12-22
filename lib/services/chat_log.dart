import 'dart:math' as math;

/// The chat bubbles of one trip, and the rule that keeps one message as one
/// bubble.
///
/// A sent message is shown at once as a pending bubble carrying a
/// `client_id`. The server echoes that id on the broadcast, and the bubble is
/// replaced by the server's copy rather than a second one being added. A
/// broadcast is also ignored when its server id is already in the list (a
/// reconnect can replay history).
class ChatLog {
  ChatLog({this.myRole = 'rider'});

  /// The role of this device's user; only its own messages can be echoes.
  final String myRole;

  final List<Map<String, dynamic>> messages = [];
  int _seq = 0;

  /// A fresh id for a message about to be sent (<= 64 chars, unique per send).
  String newClientId() =>
      'r-${DateTime.now().millisecondsSinceEpoch}-'
      '${_rng.nextInt(1 << 32).toRadixString(36)}-${_seq++}';

  static final _rng = math.Random.secure();

  /// Replaces the list with the server's history, keeping bubbles that are
  /// still pending or failed on this device.
  void loadHistory(List<Map<String, dynamic>> history) {
    final local = messages.where((m) => m['_state'] != null).toList();
    messages
      ..clear()
      ..addAll(history);
    for (final m in local) {
      final cid = m['client_id'];
      final echoed =
          cid != null && history.any((h) => h['client_id']?.toString() == cid);
      if (!echoed) messages.add(m);
    }
  }

  void addPending({
    required String clientId,
    required String body,
    required String role,
  }) {
    messages.add({
      'id': 'pending-$clientId',
      'client_id': clientId,
      'sender_role': role,
      'body': body,
      'is_system': false,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      '_state': 'pending',
      '_sentAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Applies a socket frame. Returns true when the list changed.
  bool applyEvent(Map<String, dynamic> event) {
    final type = event['type'];
    if (type == 'message') {
      final id = event['id'];
      if (id != null &&
          messages.any((m) => m['_state'] == null && m['id'] == id)) {
        return false;
      }
      final cid = event['client_id']?.toString();
      // The server sends client_id to both sides: only our own message with
      // the same id is the echo. A peer's message that happens to carry the
      // same id is a new message.
      if (cid != null &&
          cid.isNotEmpty &&
          event['sender_role']?.toString() == myRole) {
        final i = messages.indexWhere(
          (m) =>
              m['_state'] != null &&
              m['sender_role']?.toString() == myRole &&
              m['client_id']?.toString() == cid,
        );
        if (i >= 0) {
          messages[i] = Map<String, dynamic>.from(event)..remove('_state');
          return true;
        }
      }
      messages.add(Map<String, dynamic>.from(event));
      return true;
    }
    if (type == 'error') {
      final cid = event['client_id']?.toString();
      if (cid == null) return false;
      final i = messages.indexWhere((m) => m['client_id']?.toString() == cid);
      if (i < 0) return false;
      messages[i] = {
        ...messages[i],
        '_state': 'failed',
        '_reason': event['reason']?.toString(),
      };
      return true;
    }
    return false;
  }

  /// Marks pending bubbles older than [after] failed (no echo came back).
  /// Returns true when any changed.
  bool expirePending(Duration after, {DateTime? now}) {
    final t = (now ?? DateTime.now()).millisecondsSinceEpoch;
    var changed = false;
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      final sent = m['_sentAt'];
      if (m['_state'] == 'pending' &&
          sent is int &&
          t - sent >= after.inMilliseconds) {
        messages[i] = {...m, '_state': 'failed', '_reason': 'TIMEOUT'};
        changed = true;
      }
    }
    return changed;
  }

  /// Takes a bubble out (a failed one being retried); returns its body.
  String? remove(String clientId) {
    final i = messages.indexWhere(
      (m) => m['client_id']?.toString() == clientId,
    );
    if (i < 0) return null;
    return messages.removeAt(i)['body']?.toString();
  }

  void markFailed(String clientId, {String? reason}) =>
      applyEvent({'type': 'error', 'client_id': clientId, 'reason': reason});
}
