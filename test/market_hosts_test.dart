/// The country picked at sign-in selects the API host.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:saaradhigo_rider/core/app_config.dart';
import 'package:saaradhigo_rider/core/market/market_hosts.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _inBase = 'https://api.saaradhigo.com/api/v1/';
const _usBase = 'https://api.us.saaradhigo.com/api/v1/';

String _doc({String inBase = _inBase, String usBase = _usBase}) => jsonEncode({
  'version': 1,
  'markets': [
    {'code': 'IN', 'calling_code': '91', 'api_base': inBase},
    {'code': 'US', 'calling_code': '1', 'api_base': usBase},
  ],
});

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MarketHosts.instance.debugReset();
  });

  group('allowlist', () {
    test('accepts https saaradhigo.com subdomains', () {
      expect(isAllowedApiBase(_inBase), isTrue);
      expect(isAllowedApiBase('https://api.qa.saaradhigo.com/api/v1/'), isTrue);
    });
    test('rejects other hosts, http, look-alikes', () {
      expect(isAllowedApiBase('https://evil.example.com/api/v1/'), isFalse);
      expect(isAllowedApiBase('http://api.saaradhigo.com/api/v1/'), isFalse);
      expect(
        isAllowedApiBase('https://api.saaradhigo.com.evil.com/api/v1/'),
        isFalse,
      );
      expect(isAllowedApiBase('https://evilsaaradhigo.com/'), isFalse);
      // Round 17: saaradhigo.in was never ours.
      expect(isAllowedApiBase('https://api.saaradhigo.in/api/v1'), isFalse);
      expect(isAllowedApiBase(null), isFalse);
    });
  });

  group('parsing', () {
    test('valid document', () {
      final m = parseMarkets(jsonDecode(_doc()))!;
      expect(m.map((e) => e.code), ['IN', 'US']);
      expect(m.first.apiBase, 'https://api.saaradhigo.com/api/v1');
      expect(m.last.callingCode, '1');
    });
    test('drops a disallowed host, keeps the rest', () {
      final m = parseMarkets(
        jsonDecode(_doc(usBase: 'https://evil.example.com/')),
      )!;
      expect(m.map((e) => e.code), ['IN']);
    });
    test('invalid documents give null', () {
      expect(parseMarkets('nope'), isNull);
      expect(parseMarkets({'markets': []}), isNull);
      expect(parseMarkets({'version': 1, 'markets': 3}), isNull);
    });
  });

  group('fallback', () {
    test(
      'production builds: IN -> saaradhigo.com, US -> us.saaradhigo.com',
      () {
        expect(
          MarketHosts.fallbackBase('IN', nonProduction: false, buildBase: 'x'),
          'https://api.saaradhigo.com/api/v1',
        );
        expect(
          MarketHosts.fallbackBase('us', nonProduction: false, buildBase: 'x'),
          'https://api.us.saaradhigo.com/api/v1',
        );
      },
    );
    test('QA builds: both countries use the build host', () {
      for (final c in ['IN', 'US']) {
        expect(
          MarketHosts.fallbackBase(
            c,
            nonProduction: true,
            buildBase: 'https://api.qa.saaradhigo.com/api/v1/',
          ),
          'https://api.qa.saaradhigo.com/api/v1',
        );
      }
    });
    test('failed fetch keeps the built-in answer', () async {
      final hosts = MarketHosts(
        client: MockClient((_) async => http.Response('boom', 500)),
      );
      await hosts.fetch();
      await hosts.select('US');
      // Test builds are non-production: the build host answers.
      expect(AppConfig.baseUrl, AppConfig.buildBaseUrl);
    });
  });

  group('choosing a country', () {
    test('IN and US pick their own base from the list', () async {
      final hosts = MarketHosts(
        client: MockClient((_) async => http.Response(_doc(), 200)),
      );
      await hosts.fetch();
      await hosts.select('US');
      expect(AppConfig.baseUrl, 'https://api.us.saaradhigo.com/api/v1');
      expect(AppConfig.wsBaseUrl, 'wss://api.us.saaradhigo.com/ws');
      await hosts.select('IN');
      expect(AppConfig.baseUrl, 'https://api.saaradhigo.com/api/v1');
    });
    test('phone calling code selects the market', () async {
      final hosts = MarketHosts(
        client: MockClient((_) async => http.Response(_doc(), 200)),
      );
      await hosts.fetch();
      await hosts.selectForPhone('+12085550120');
      expect(hosts.selectedCode, 'US');
      await hosts.selectForPhone('+919876543210');
      expect(hosts.selectedCode, 'IN');
    });
    test('a hostile list entry is ignored', () async {
      final hosts = MarketHosts(
        client: MockClient(
          (_) async => http.Response(
            _doc(usBase: 'https://evil.example.com/api/v1/'),
            200,
          ),
        ),
      );
      await hosts.fetch();
      await hosts.select('US');
      expect(AppConfig.baseUrl, AppConfig.buildBaseUrl);
    });
    test('markets/ is fetched at most once per start', () async {
      var calls = 0;
      final hosts = MarketHosts(
        client: MockClient((_) async {
          calls++;
          return http.Response(_doc(), 200);
        }),
      );
      await hosts.fetch();
      await hosts.fetch();
      expect(calls, 1);
    });
  });

  group('persistence', () {
    test('the choice and list survive a restart; sign-out clears it', () async {
      final first = MarketHosts(
        client: MockClient((_) async => http.Response(_doc(), 200)),
      );
      await first.fetch();
      await first.select('US');

      AppConfig.hostOverride = null;
      AppConfig.wsHostOverride = null;
      final second = MarketHosts();
      await second.restore();
      expect(second.selectedCode, 'US');
      expect(AppConfig.baseUrl, 'https://api.us.saaradhigo.com/api/v1');

      await second.clear();
      expect(AppConfig.baseUrl, AppConfig.buildBaseUrl);
      final third = MarketHosts();
      await third.restore();
      expect(third.selectedCode, isNull);
    });
  });
}
