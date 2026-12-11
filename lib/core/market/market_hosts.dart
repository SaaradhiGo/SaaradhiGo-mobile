/// Which API host the app talks to, chosen by the country picked at sign-in.
///
/// India and the US run as separate deployments. `GET <api base>/markets/`
/// lists them; when that cannot be fetched or is invalid, a built-in list is
/// used. QA and dev builds send both countries to the build's own host.
///
/// An `api_base` is accepted only when it is https and its host is
/// `saaradhigo.com`/`saaradhigo.in` or a subdomain of them; anything else is
/// ignored and the built-in answer is used. The chosen country is persisted
/// and kept until sign-out.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../app_config.dart';

@immutable
class MarketHost {
  const MarketHost({
    required this.code,
    required this.apiBase,
    this.callingCode = '',
  });

  final String code;

  /// No trailing slash, matching `AppConfig.baseUrl`.
  final String apiBase;
  final String callingCode;
}

/// True when [url] is https and its host is a saaradhigo.com / .in domain.
bool isAllowedApiBase(String? url) {
  if (url == null) return false;
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
  if (uri.hasPort && uri.port != 443) return false;
  if (uri.userInfo.isNotEmpty) return false;
  final host = uri.host.toLowerCase();
  return host.endsWith('.saaradhigo.com') || host.endsWith('.saaradhigo.in');
}

String _trimSlash(String s) => s.trim().replaceAll(RegExp(r'/+$'), '');

/// Parses the `markets/` body. Returns null when the document is invalid;
/// entries with a disallowed api_base are dropped individually.
List<MarketHost>? parseMarkets(Object? decoded) {
  if (decoded is! Map || decoded['version'] is! int) return null;
  final list = decoded['markets'];
  if (list is! List) return null;
  final out = <MarketHost>[];
  for (final m in list) {
    if (m is! Map) continue;
    final code = m['code'];
    final base = m['api_base'];
    if (code is! String || base is! String || !isAllowedApiBase(base)) continue;
    out.add(
      MarketHost(
        code: code.toUpperCase(),
        apiBase: _trimSlash(base),
        callingCode: (m['calling_code'] ?? '').toString(),
      ),
    );
  }
  return out.isEmpty ? null : out;
}

class MarketHosts {
  MarketHosts({http.Client? client, this.timeout = const Duration(seconds: 6)})
    : _client = client;

  static final MarketHosts instance = MarketHosts();

  static const cacheKey = 'market_hosts_cache_v1';
  static const selectedKey = 'market_host_code_v1';

  static const productionFallback = <String, String>{
    'IN': 'https://api.saaradhigo.in/api/v1',
    'US': 'https://api.saaradhigo.com/api/v1',
  };

  final http.Client? _client;
  final Duration timeout;

  List<MarketHost> _markets = const [];
  bool _fetched = false;
  String? _selected;

  String? get selectedCode => _selected;

  /// Build-time answer for a country when no list entry applies.
  /// Null for a country we have no deployment for.
  static String? fallbackBase(
    String code, {
    required bool nonProduction,
    required String buildBase,
  }) {
    final c = code.toUpperCase();
    if (!productionFallback.containsKey(c)) return null;
    return nonProduction ? _trimSlash(buildBase) : productionFallback[c];
  }

  /// A build that is allowed to point at a non-production host.
  static bool get _nonProduction =>
      !AppConfig.isProduction ||
      AppConfig.allowNonProductionHost ||
      AppConfig.labelForHost(AppConfig.buildBaseUrl) != 'PRODUCTION';

  /// The api base for a country: list entry, else the built-in fallback.
  String? baseFor(String code) {
    final c = code.toUpperCase();
    for (final m in _markets) {
      if (m.code == c) return m.apiBase;
    }
    return fallbackBase(
      c,
      nonProduction: _nonProduction,
      buildBase: AppConfig.buildBaseUrl,
    );
  }

  /// wss://host/ws for an api base.
  static String wsFor(String apiBase) {
    final u = Uri.parse(apiBase);
    return 'wss://${u.host}/ws';
  }

  /// Makes [code] the active market host and remembers it.
  Future<void> select(String code, {bool persist = true}) async {
    final base = baseFor(code);
    if (base == null) return;
    _selected = code.toUpperCase();
    _apply(base);
    if (!persist) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(selectedKey, _selected!);
    } catch (_) {}
  }

  /// Chooses the market whose calling code prefixes [e164].
  Future<void> selectForPhone(String? e164) async {
    final digits = (e164 ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    final known = <String, String>{
      for (final m in _markets)
        if (m.callingCode.isNotEmpty) m.callingCode: m.code,
    };
    known.putIfAbsent('91', () => 'IN');
    known.putIfAbsent('1', () => 'US');
    final codes = known.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final cc in codes) {
      if (digits.startsWith(cc)) {
        await select(known[cc]!);
        return;
      }
    }
  }

  void _apply(String base) {
    if (_trimSlash(base) == _trimSlash(AppConfig.buildBaseUrl)) {
      AppConfig.hostOverride = null;
      AppConfig.wsHostOverride = null;
    } else {
      AppConfig.hostOverride = base;
      AppConfig.wsHostOverride = wsFor(base);
    }
  }

  /// Reads the cached list and the persisted choice. Call before the first
  /// frame. Never throws.
  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(cacheKey);
      if (raw != null && raw.isNotEmpty) {
        _markets = parseMarkets(jsonDecode(raw)) ?? const [];
      }
      final code = prefs.getString(selectedKey);
      if (code != null && code.isNotEmpty) {
        await select(code, persist: false);
      }
    } on Object catch (e) {
      debugPrint('MarketHosts: restore failed (${e.runtimeType})');
    }
  }

  /// Fetches `markets/` from the current host, at most once per app start.
  /// A failure or an invalid body keeps the cached/built-in list.
  Future<void> fetch() async {
    if (_fetched) return;
    _fetched = true;
    final client = _client ?? http.Client();
    try {
      final response = await client
          .get(Uri.parse('${AppConfig.baseUrl}/markets/'))
          .timeout(timeout);
      if (response.statusCode != 200) return;
      final parsed = parseMarkets(jsonDecode(response.body));
      if (parsed == null) return;
      _markets = parsed;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(cacheKey, response.body);
      } catch (_) {}
      // The list may move the host for a country already chosen.
      final sel = _selected;
      if (sel != null) await select(sel, persist: false);
    } on Object catch (e) {
      debugPrint('MarketHosts: markets fetch failed (${e.runtimeType})');
    } finally {
      if (_client == null) client.close();
    }
  }

  /// Sign-out: forget the choice and go back to the build's host.
  Future<void> clear() async {
    _selected = null;
    AppConfig.hostOverride = null;
    AppConfig.wsHostOverride = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(selectedKey);
    } catch (_) {}
  }

  @visibleForTesting
  void debugReset() {
    _markets = const [];
    _fetched = false;
    _selected = null;
    AppConfig.hostOverride = null;
    AppConfig.wsHostOverride = null;
  }
}
