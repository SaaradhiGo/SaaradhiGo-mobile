/// Rider notifications (15 Dec items 1 and 2).
///
/// 1. The host. `NotificationService` kept `static final _baseUrl =
///    AppConfig.baseUrl`, read once, so it stayed on the build-time host after
///    the rider chose a country at sign-in (MarketHosts, rider #90) while the
///    rest of the app moved to the market's server. It now reads the host on
///    every request, as ApiService and WalletService do since #90.
///
/// 2. Duplicates. "Load more" read `_currentPage` (still 1) before
///    incrementing it, so the first scroll to the bottom fetched page 1 again
///    and every notification on it was listed twice. Pages are offsets, so a
///    notification arriving between two reads also repeats a row. The provider
///    now asks for the next page and keeps one row per id; the screen keys each
///    row by that id.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/core/app_config.dart';
import 'package:saaradhigo_rider/providers/notification_provider.dart';
import 'package:saaradhigo_rider/screens/home/notification_screen.dart';
import 'package:saaradhigo_rider/services/models/notification_model.dart';
import 'package:saaradhigo_rider/services/notification_service.dart';
import 'package:saaradhigo_rider/services/token_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _row(int id) => {
  'id': id,
  'title': 'Notification $id',
  'message': 'Message $id',
  'is_read': false,
  'created_at': '2026-12-14T09:00:00Z',
};

/// A server with [pages] of rows (DRF pagination), recording every request.
MockClient _server(Map<int, List<int>> pages, List<http.Request> seen) =>
    MockClient((request) async {
      seen.add(request);
      if (request.method != 'GET') return http.Response('{}', 200);
      final page = int.parse(request.url.queryParameters['page'] ?? '1');
      final ids = pages[page] ?? const <int>[];
      return http.Response(
        jsonEncode({
          'results': [for (final id in ids) _row(id)],
          'next': pages.containsKey(page + 1) ? 'next' : null,
        }),
        200,
      );
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'access_token': 'access-aaa'});
    TokenStore.resetSessionRevocationCacheForTests();
    await TokenStore.writeTokens(
      accessToken: 'access-aaa',
      refreshToken: 'refresh-bbb',
    );
  });

  tearDown(() => AppConfig.hostOverride = null);

  group('the host comes from the markets list, at request time', () {
    test('a service built before the country was chosen follows it', () async {
      final seen = <http.Request>[];
      // Built first, as the app builds it at start-up.
      final service = NotificationService(
        client: _server({
          1: [1],
        }, seen),
      );

      AppConfig.hostOverride = 'https://api.example-market.test/api/v1';
      await service.fetchNotifications('t');
      await service.markAsRead('t', 1);
      await service.markAllAsRead('t');

      expect(seen, hasLength(3));
      for (final r in seen) {
        expect(r.url.host, 'api.example-market.test', reason: '${r.url}');
      }
      expect(seen[1].method, 'PATCH');
      expect(seen[1].url.path, '/api/v1/rider/notifications/1/read/');
      expect(seen[2].url.path, '/api/v1/rider/notifications/read-all/');
    });

    test('with no market chosen it is the build host', () async {
      final seen = <http.Request>[];
      await NotificationService(
        client: _server({
          1: [1],
        }, seen),
      ).fetchNotifications('t');
      expect(seen.single.url.toString(), startsWith(AppConfig.buildBaseUrl));
    });
  });

  group('one row per notification', () {
    test('load more asks for page 2, not page 1 again', () async {
      final seen = <http.Request>[];
      final provider = NotificationProvider(
        notificationService: NotificationService(
          client: _server({
            1: [5, 4],
            2: [3, 2],
            3: [1],
          }, seen),
        ),
      );
      await provider.fetchNotifications();
      await provider.fetchNotifications(isRefresh: false);
      await provider.fetchNotifications(isRefresh: false);

      expect(seen.map((r) => r.url.queryParameters['page']), ['1', '2', '3']);
      expect(provider.notifications.map((n) => n.id), [5, 4, 3, 2, 1]);
      expect(provider.hasNextPage, isFalse);
    });

    test('a row repeated across pages (a new arrival) is kept once', () async {
      final provider = NotificationProvider(
        notificationService: NotificationService(
          client: _server({
            1: [6, 5, 4],
            // Notification 7 arrived after page 1 was read: 4 slid onto page 2.
            2: [4, 3, 2],
          }, []),
        ),
      );
      await provider.fetchNotifications();
      await provider.fetchNotifications(isRefresh: false);
      expect(provider.notifications.map((n) => n.id), [6, 5, 4, 3, 2]);
      expect(provider.unreadCount, 5);
    });

    test('a page with the same id twice is kept once', () {
      NotificationModel n(int id) => NotificationModel(
        id: id,
        title: '$id',
        message: '',
        isRead: false,
        createdAt: DateTime(2026, 12, 14),
      );
      expect(
        NotificationProvider.dedupeById([n(1), n(2), n(1)]).map((e) => e.id),
        [1, 2],
      );
    });

    testWidgets('the screen shows each notification once while paging', (
      t,
    ) async {
      await t.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final provider = NotificationProvider(
        notificationService: NotificationService(
          client: _server({
            1: [for (var i = 30; i > 15; i--) i],
            2: [for (var i = 16; i > 0; i--) i], // 16 repeats
          }, []),
        ),
      );
      await t.pumpWidget(
        ChangeNotifierProvider<NotificationProvider>.value(
          value: provider,
          child: const MaterialApp(home: NotificationScreen()),
        ),
      );
      // The "more" row is a spinner, which never settles: pump in steps
      // until [done] (the token and HTTP reads are real async work, slower on
      // CI), with a generous cap.
      Future<void> settle(bool Function() done) async {
        for (var i = 0; i < 200 && !done(); i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)),
          );
          await t.pump(const Duration(milliseconds: 100));
        }
        await t.pump(const Duration(milliseconds: 100));
      }

      await settle(() => provider.notifications.length == 15);
      await t.drag(find.byType(ListView), const Offset(0, -6000));
      await settle(() => !provider.hasNextPage && !provider.isFetchingMore);
      await t.drag(find.byType(ListView), const Offset(0, -6000));
      await t.pump(const Duration(milliseconds: 300));

      expect(t.takeException(), isNull);
      expect(provider.notifications, hasLength(30));
      // The repeated row and the last row are each on screen once.
      await t.scrollUntilVisible(find.byKey(const ValueKey<int>(16)), -300);
      expect(find.byKey(const ValueKey<int>(16)), findsOneWidget);
      await t.scrollUntilVisible(find.byKey(const ValueKey<int>(1)), 300);
      expect(find.byKey(const ValueKey<int>(1)), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.drag(find.byType(ListView), const Offset(0, 9000));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey<int>(30)), findsOneWidget);
    });
  });
}
