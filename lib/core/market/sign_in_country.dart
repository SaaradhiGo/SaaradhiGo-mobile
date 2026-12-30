/// The countries a rider can sign in from, and which one a fresh install
/// starts on.
///
/// Before sign-in the app has no account, so the market (default India) was
/// only ever changed by `refreshForPhone` after a sign-in: a fresh install
/// could never sign in with a US number. The sign-in screen now asks.
library;

import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum SignInCountry {
  india('IN', '91', '\u{1F1EE}\u{1F1F3}'),
  usa('US', '1', '\u{1F1FA}\u{1F1F8}');

  const SignInCountry(this.isoCode, this.callingCode, this.flag);

  /// ISO country code, as the market config knows it.
  final String isoCode;
  final String callingCode;
  final String flag;

  String get dialPrefix => '+$callingCode';

  /// The number sent to the server: dial prefix then the digits typed. India
  /// is `+91XXXXXXXXXX`, exactly as before.
  String phoneFor(String nationalNumber) => '$dialPrefix$nationalNumber';
}

/// SIM country first, then the network's, then the device locale's country;
/// India and the United States map to themselves, anything else (or nothing)
/// to India.
SignInCountry defaultSignInCountry({
  String? simIso,
  String? networkIso,
  String? localeCountry,
}) {
  SignInCountry? pick(String? iso) {
    switch (iso?.trim().toUpperCase()) {
      case 'IN':
        return SignInCountry.india;
      case 'US':
        return SignInCountry.usa;
    }
    return null;
  }

  // A SIM that answers (any country) decides; only an absent SIM falls
  // through to the network, and only an absent network to the locale.
  for (final iso in [simIso, networkIso]) {
    final v = iso?.trim() ?? '';
    if (v.isNotEmpty) return pick(v) ?? SignInCountry.india;
  }
  return pick(localeCountry) ?? SignInCountry.india;
}

/// Looks up the country for a fresh install. The lookups are parameters so a
/// test can answer without a phone; they default to the platform channel,
/// which answers null where there is none (tests, web), so the device locale
/// decides. On iOS (no SIM access) the SIM answer is the device's Region.
Future<SignInCountry> resolveSignInCountry({
  Future<String?> Function() sim = readSimCountry,
  Future<String?> Function() network = readNetworkCountry,
  String? localeCountry,
}) async => defaultSignInCountry(
  simIso: await sim(),
  networkIso: await network(),
  localeCountry:
      localeCountry ?? PlatformDispatcher.instance.locale.countryCode,
);

const _channel = MethodChannel('saaradhigo/sim');

/// The SIM's country (ISO, lower case from Android), or null when there is no
/// SIM, no permission need, or no platform support (web, tests). On iOS, the
/// device's Region setting (ios/Runner/DeviceCountry.swift).
Future<String?> readSimCountry() => _read('simCountry');

/// The mobile network's country, or null in the same cases.
Future<String?> readNetworkCountry() => _read('networkCountry');

Future<String?> _read(String method) async {
  if (kIsWeb) return null;
  try {
    final iso = await _channel.invokeMethod<String>(method);
    return (iso == null || iso.isEmpty) ? null : iso;
  } on Object {
    return null;
  }
}
