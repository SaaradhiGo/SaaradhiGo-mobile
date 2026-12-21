/// Where a guest is sent to sign in, and where signing in returns to.
///
/// A guest who taps Book, or a menu item that needs an account, gets the
/// sign-in screen pushed on top of where they are. The code screen and (for a
/// new account) profile setup are pushed on top of that. Finishing pops all of
/// them, so the guest lands back on the same screen with the same booking.
library;

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../core/guest_session.dart';

/// The screens of signing in.
const kAuthRoutes = {'/login', '/otp', '/sign-up-details', '/profile-setup'};

/// Screens a guest may open. Everything else needs an account.
const kGuestRoutes = {
  '/splash',
  '/login',
  '/otp',
  '/sign-up-details',
  '/profile-setup',
  '/home',
  '/set-destination',
  '/route-map',
  '/about',
};

/// Why sign-in was opened from inside the app; says so on the sign-in screen.
enum SignInReason { book, account }

/// The sign-in location for [reason], optionally continuing to [next].
String signInLocation({SignInReason? reason, String? next}) => Uri(
  path: '/login',
  queryParameters: {if (reason != null) 'return': reason.name, 'next': ?next},
).toString();

/// The router's redirect: a guest opening a screen that needs an account (a
/// deep link, a notification, a stray push) goes to sign-in, and on to that
/// screen afterwards. Home's Trips, Wallet and Account tabs count as such.
String? guestRedirect(Uri uri) {
  if (!GuestSession.instance.isGuest) return null;
  final path = uri.path;
  final tab = uri.queryParameters['tab'] ?? '0';
  if (kGuestRoutes.contains(path) && !(path == '/home' && tab != '0')) {
    return null;
  }
  return signInLocation(reason: SignInReason.account, next: uri.toString());
}

/// Where the app opens. A token holder whose account has no name yet (sign-up
/// left before the name step) finishes profile setup first.
String launchLocation({
  required bool firstLaunch,
  String? token,
  String? fullName,
}) {
  if (firstLaunch) return '/splash';
  if (token == null || token.isEmpty) return '/login';
  if ((fullName ?? '').trim().isEmpty) return '/profile-setup';
  return '/home';
}

/// The screen sign-in was asked for by (the `next` of [signInLocation]);
/// set by each sign-in screen as it opens (null when it has none), cleared
/// when that screen goes away by Back, pop or "Skip for now", and used once by
/// [finishSignIn].
String? pendingNext;

/// Runs [then] now for a signed-in rider. For a guest, opens sign-in on top of
/// this screen first and runs [then] only if they come back signed in.
/// Returns whether the rider has an account now.
Future<bool> requireAccount(
  BuildContext context, {
  SignInReason reason = SignInReason.account,
  VoidCallback? then,
}) async {
  if (GuestSession.instance.isGuest) {
    FocusManager.instance.primaryFocus?.unfocus();
    await GoRouter.of(context).push(signInLocation(reason: reason));
    if (GuestSession.instance.isGuest) return false;
  }
  then?.call();
  return true;
}

/// After a successful sign-in (code accepted, password accepted, or profile
/// saved). Opened from inside the app: pops the sign-in screens back to where
/// the rider was. Otherwise: home. Then on to [next] when sign-in was asked
/// for by a screen that needs an account.
void finishSignIn(BuildContext context, {String? next}) {
  GuestSession.instance.leave();
  final router = GoRouter.of(context);
  final matches = router.routerDelegate.currentConfiguration.matches;
  final locations = [for (final m in matches) m.matchedLocation];
  next ??= pendingNext;
  pendingNext = null;
  var authOnTop = 0;
  for (final l in locations.reversed) {
    if (!kAuthRoutes.contains(l)) break;
    authOnTop++;
  }
  if (authOnTop > 0 && authOnTop < locations.length) {
    for (var i = 0; i < authOnTop; i++) {
      router.pop();
    }
  } else {
    router.go('/home');
  }
  if (next != null && next.isNotEmpty) router.push(next);
}
