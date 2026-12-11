/// The countries a rider can sign in from, and which one a fresh install
/// starts on.
///
/// Before sign-in the app has no account, so the market (default India) was
/// only ever changed by `refreshForPhone` after a sign-in: a fresh install
/// could never sign in with a US number. The sign-in screen now asks.
library;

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

/// SIM country first, then the device locale's country; India and the United
/// States map to themselves, anything else (or nothing) to India.
SignInCountry defaultSignInCountry({String? simIso, String? localeCountry}) {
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
  // through to the locale.
  final sim = simIso?.trim() ?? '';
  if (sim.isNotEmpty) return pick(sim) ?? SignInCountry.india;
  return pick(localeCountry) ?? SignInCountry.india;
}

const _channel = MethodChannel('saaradhigo/sim');

/// The SIM's country (ISO, lower case from Android), or null when there is no
/// SIM, no permission need, or no platform support (iOS, web, tests).
Future<String?> readSimCountry() async {
  if (kIsWeb) return null;
  try {
    final iso = await _channel.invokeMethod<String>('simCountry');
    return (iso == null || iso.isEmpty) ? null : iso;
  } on Object {
    return null;
  }
}
