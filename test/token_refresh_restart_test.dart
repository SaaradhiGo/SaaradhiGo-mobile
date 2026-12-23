/// Round 9: a rider who restarts the app during a token refresh stays signed in.
///
/// Refresh tokens are single-use on the server. Two ways the app could end up
/// presenting an already-rotated one after a restart, and so be signed out:
///
///  1. The refresh reached the server (which rotated) but the answer never
///     reached the app: killed, or timed out. The app must keep its session
///     and try again on the next launch; the server accepts the old token
///     once more while its replacement is unused (backend
///     servers/auth_user/refresh_replay.py).
///  2. The answer arrived but the secure-storage write failed: the new pair
///     went to prefs only, and the stale secure copy used to win the read.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:saaradhigo_rider/services/api_service.dart';
import 'package:saaradhigo_rider/services/session_events.dart';
import 'package:saaradhigo_rider/services/token_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SecureStore extends FlutterSecureStoragePlatform {
  _SecureStore(this.data);
  final Map<String, String> data;
  bool failWrite = false;

  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) async => data.containsKey(key);

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) async => data.remove(key);

  @override
  Future<void> deleteAll({required Map<String, String> options}) async =>
      data.clear();

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) async => data[key];

  @override
  Future<Map<String, String>> readAll({
    required Map<String, String> options,
  }) async => data;

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) async {
    if (failWrite) {
      throw PlatformException(code: 'Exception encountered');
    }
    data[key] = value;
  }
}

http.Response _pair(String access, String refresh) => http.Response(
  jsonEncode({
    'status': 'success',
    'data': {'token': access, 'refresh_token': refresh},
  }),
  200,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _SecureStore secure;
  var expiredEvents = 0;
  late StreamSubscription<void> sub;

  setUp(() {
    secure = _SecureStore({
      'access_token': 'old-access',
      'refresh_token': 'old-refresh',
    });
    FlutterSecureStoragePlatform.instance = secure;
    SharedPreferences.setMockInitialValues({
      'access_token': 'old-access',
      'refresh_token': 'old-refresh',
    });
    TokenStore.resetSessionRevocationCacheForTests();
    expiredEvents = 0;
    sub = SessionEvents.expired.listen((_) => expiredEvents++);
  });

  tearDown(() => sub.cancel());

  test('answer lost mid-refresh, then a restart: still signed in', () async {
    // Launch 1: the server rotates, but the answer never arrives.
    final presented = <String>[];
    final lost = ApiService(
      client: MockClient((req) async {
        presented.add(jsonDecode(req.body)['refresh_token'] as String);
        throw TimeoutException('answer lost');
      }),
    );
    expect(await lost.refreshAccessToken(), isNull);
    expect(expiredEvents, 0, reason: 'a lost answer is not a refused session');
    expect(await TokenStore.readRefreshToken(), 'old-refresh');

    // Launch 2: a fresh process presents the same token; the server accepts
    // it once more (its replacement was never used) and the rider carries on.
    TokenStore.resetSessionRevocationCacheForTests();
    final relaunched = ApiService(
      client: MockClient((req) async {
        presented.add(jsonDecode(req.body)['refresh_token'] as String);
        return _pair('new-access', 'new-refresh');
      }),
    );
    expect(await relaunched.refreshAccessToken(), 'new-access');
    expect(presented, ['old-refresh', 'old-refresh']);
    expect(await TokenStore.readAccessToken(), 'new-access');
    expect(await TokenStore.readRefreshToken(), 'new-refresh');
    expect(expiredEvents, 0);
  });

  test('a refused refresh still signs out (the server said no)', () async {
    final api = ApiService(
      client: MockClient((_) async => http.Response('{"status":"error"}', 400)),
    );
    expect(await api.refreshAccessToken(), isNull);
    await Future<void>.delayed(Duration.zero);
    expect(expiredEvents, 1);
    expect(await TokenStore.readRefreshToken(), isNull);
  });

  test(
    'secure write fails during refresh: the restart reads the NEW pair',
    () async {
      secure.failWrite = true;
      final api = ApiService(
        client: MockClient((_) async => _pair('new-access', 'new-refresh')),
      );
      expect(await api.refreshAccessToken(), 'new-access');
      expect(
        secure.data['refresh_token'],
        'old-refresh',
        reason: 'the stale copy is still in secure storage',
      );

      // Restart.
      TokenStore.resetSessionRevocationCacheForTests();
      secure.failWrite = false;
      expect(await TokenStore.readRefreshToken(), 'new-refresh');
      expect(await TokenStore.readAccessToken(), 'new-access');
      expect(
        secure.data['refresh_token'],
        'new-refresh',
        reason: 'the stale secure copy is put right',
      );
    },
  );

  test(
    'ten restarts with no refresh in between keep the same session',
    () async {
      for (var i = 0; i < 10; i++) {
        TokenStore.resetSessionRevocationCacheForTests();
        expect(await TokenStore.readAccessToken(), 'old-access');
        expect(await TokenStore.readRefreshToken(), 'old-refresh');
      }
    },
  );
}
