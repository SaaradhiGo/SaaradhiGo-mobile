/// A rider looking around before signing in ("Skip for now").
///
/// A guest sees the map, searches a destination and sees ride options with
/// fares, all from the backend's public endpoints. A guest never makes an
/// authenticated request: no saved places, no trips, no notifications, no
/// reverse-geocode (auth-only on the server). Booking, or any menu item that
/// needs an account, opens sign-in on top of where the guest is, and signing
/// in returns there (see navigation/auth_gate.dart).
///
/// Guest mode lives in memory only. Nothing is written to disk and no token is
/// held, so reopening the app shows sign-in again.
library;

import 'package:flutter/foundation.dart';

class GuestSession extends ChangeNotifier {
  GuestSession._();

  static final GuestSession instance = GuestSession._();

  bool _guest = false;

  /// True between "Skip for now" and a successful sign-in.
  bool get isGuest => _guest;

  /// Requests the guard in AppHttpClient refused because they were not public.
  /// Always empty when the app behaves; a test fails on anything here.
  final List<String> blocked = [];

  void enter() {
    if (_guest) return;
    _guest = true;
    notifyListeners();
  }

  /// Signed in (or signed out to the sign-in screen): no longer a guest.
  void leave() {
    if (!_guest) return;
    _guest = false;
    notifyListeners();
  }

  /// The backend paths a guest may call (AllowAny on the server). Matched as
  /// prefixes of the URL path.
  static const publicPaths = <String>[
    '/auth/otp/',
    '/auth/login/',
    '/auth/email/login/',
    '/auth/email/register/',
    '/auth/password/forgot/',
    '/ride/estimate-fare/',
    '/ride/maps/geocode',
    '/ride/maps/place-details',
    '/ride/maps/directions',
    '/ride/maps/meter/',
    '/pricing/vehicle-types/',
    '/app-config/',
    '/markets/',
    '/config/',
  ];

  /// True when [url] is a public endpoint. The API base may carry a prefix
  /// (`/api/v1`), so the path only has to contain a public path segment.
  static bool isPublic(Uri url) {
    final path = url.path;
    for (final p in publicPaths) {
      final at = path.indexOf(p);
      if (at < 0) continue;
      // Only the API prefix may come before it, never another resource.
      final before = path.substring(0, at);
      if (before.isEmpty || RegExp(r'^(/api)?(/v\d+)?$').hasMatch(before)) {
        return true;
      }
    }
    return false;
  }

  /// Whether a request may leave the device right now.
  bool allows(Uri url, Map<String, String> headers) {
    if (!_guest) return true;
    final authed = (headers['Authorization'] ?? '').isNotEmpty;
    return !authed && isPublic(url);
  }

  @visibleForTesting
  void reset() {
    _guest = false;
    blocked.clear();
  }
}
