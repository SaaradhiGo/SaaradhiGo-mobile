import 'dart:async';

/// The longest a signed-in view may show its loading skeleton: after this a
/// section shows its error state with Try again instead of waiting on.
const Duration kLoadTimeout = Duration(seconds: 10);

/// Thrown by a signed-in load that failed, timed out or was refused, so the
/// view shows its error state instead of zeros or an endless spinner.
class LoadFailure implements Exception {
  const LoadFailure(this.reason);
  final String reason;
  @override
  String toString() => 'LoadFailure($reason)';
}

/// Fired when the session cannot be recovered (the refresh token was refused
/// or is gone). The app listens and goes to Log in with a message.
class SessionEvents {
  SessionEvents._();

  static final StreamController<void> _expired =
      StreamController<void>.broadcast();

  static Stream<void> get expired => _expired.stream;

  /// True while the rider deletes their own account: the refusals that follow
  /// are expected, so nothing says the session expired.
  static bool muteExpired = false;

  static void emitExpired() {
    if (!muteExpired) _expired.add(null);
  }

  static final StreamController<void> _signedOut =
      StreamController<void>.broadcast(sync: true);

  /// Fired when the account signs out, so screens drop what they hold of it.
  static Stream<void> get signedOut => _signedOut.stream;

  static void emitSignedOut() => _signedOut.add(null);
}
