/// People the rider has booked for before, newest first, at most
/// [RecentPassengers.max] per country. These are other people's phone numbers:
/// kept only in the device's secure storage, never logged, and wiped on
/// sign-out.
library;

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'passenger.dart';

class RecentPassengers {
  RecentPassengers._();

  static const max = 5;
  static const _countries = ['IN', 'US'];

  static const _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  static String _key(String countryCode) =>
      'recent_passengers_${countryCode.toUpperCase() == 'US' ? 'US' : 'IN'}';

  /// Empty when nothing is saved or secure storage cannot be read.
  static Future<List<Passenger>> load(String countryCode) async {
    try {
      final raw = await _secure.read(key: _key(countryCode));
      if (raw == null) return [];
      return [
        for (final e in jsonDecode(raw) as List)
          Passenger(name: e['name'] as String, phone: e['phone'] as String),
      ];
    } catch (_) {
      return [];
    }
  }

  /// Puts [p] first, replacing an entry with the same number.
  static Future<void> save(String countryCode, Passenger p) async {
    final list = await load(countryCode);
    await _write(
      countryCode,
      [p, ...list.where((e) => e.phone != p.phone)].take(max),
    );
  }

  static Future<void> remove(String countryCode, String phone) async {
    final list = await load(countryCode);
    await _write(countryCode, list.where((e) => e.phone != phone));
  }

  static Future<void> clear() async {
    for (final c in _countries) {
      try {
        await _secure.delete(key: _key(c));
      } catch (_) {}
    }
  }

  static Future<void> _write(
    String countryCode,
    Iterable<Passenger> list,
  ) async {
    try {
      await _secure.write(
        key: _key(countryCode),
        value: jsonEncode([
          for (final p in list) {'name': p.name, 'phone': p.phone},
        ]),
      );
    } catch (_) {
      // Best effort: a phone without secure storage keeps no list.
    }
  }
}
