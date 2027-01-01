/// Which trip chat is on screen, so a message for it is not also announced.
class ChatPresence {
  static final List<int> _open = [];
  static final Map<int, DateTime> _announced = {};

  static void open(int tripId) => _open.add(tripId);
  static void close(int tripId) => _open.remove(tripId);
  static bool isOpen(int tripId) => _open.contains(tripId);

  /// True when a new message of [tripId] should be announced now: its chat is
  /// not on screen, and it was not announced in the last few seconds (the push
  /// and the unread count both report the same message).
  static bool claimNotice(int tripId, {DateTime? now}) {
    if (isOpen(tripId)) return false;
    final t = now ?? DateTime.now();
    final last = _announced[tripId];
    if (last != null && t.difference(last) < const Duration(seconds: 20)) {
      return false;
    }
    _announced[tripId] = t;
    return true;
  }

  static void reset() {
    _open.clear();
    _announced.clear();
  }
}
