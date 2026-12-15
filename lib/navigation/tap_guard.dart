/// Lets one tap through, once: a double tap on a menu row must not navigate
/// twice.
///
/// The home menu's rows close the drawer (`Navigator.pop`) and then push a
/// screen. A second tap before the drawer has gone popped again, now the
/// page under it, and pushed again: two navigations racing in one frame, the
/// likely source of the Navigator's duplicate page key assertion
/// (`!keyReservation.contains(key)`) reported on the notifications bell.
///
/// Held by the drawer's State, so each opening of the drawer gets one tap; a
/// latch, not a timer, so it never drops a deliberate later tap.
library;

class TapGuard {
  bool _used = false;

  /// True for the first tap, false for every one after it.
  bool allow() {
    if (_used) return false;
    _used = true;
    return true;
  }
}
