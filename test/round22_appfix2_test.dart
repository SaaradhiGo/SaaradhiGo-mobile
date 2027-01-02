/// Round 22, batch 2: deleting the account says so (not "session expired"), a
/// deleted driver is no name, and Netbanking is translated.
/// `SG_SHOTS=<folder>` also writes the screens at 360x640.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/navigation/session_end.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/screens/auth/login_screen.dart';
import 'package:saaradhigo_rider/services/api_service.dart';
import 'package:saaradhigo_rider/services/token_store.dart';
import 'package:saaradhigo_rider/ui/account_widgets.dart';
import 'package:saaradhigo_rider/ui/appearance_settings.dart';
import 'package:saaradhigo_rider/ui/delete_account.dart';
import 'package:saaradhigo_rider/ui/ride_rating_panel.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';
import 'package:saaradhigo_rider/ui/sg_tokens.dart';
import 'package:saaradhigo_rider/ui/trip_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/rider_ui_fixtures.dart' show loadSgFonts;

const _shot = Key('shot');

Widget _app(GoRouter router, String lang, AuthProvider? auth) {
  final app = MaterialApp.router(
    debugShowCheckedModeBanner: false,
    locale: Locale(lang),
    theme: ThemeData(
      fontFamily: 'Inter',
      fontFamilyFallback: const ['NotoSansTelugu'],
    ),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
    builder: (_, child) => RepaintBoundary(key: _shot, child: child),
  );
  return auth == null
      ? app
      : ChangeNotifierProvider<AuthProvider>.value(value: auth, child: app);
}

GoRouter _one(Widget child) => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => Scaffold(
        backgroundColor: SgColors.bg200,
        body: SafeArea(child: child),
      ),
    ),
  ],
);

void _phone(WidgetTester t) {
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = const Size(720, 1280);
  addTearDown(t.view.reset);
}

Future<void> _save(WidgetTester t, String name) async {
  final dir = Platform.environment['SG_SHOTS'];
  if (dir == null) return;
  await t.runAsync(() async {
    final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(_shot));
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$dir/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(loadSgFonts);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TokenStore.resetSessionRevocationCacheForTests();
  });

  for (final lang in ['en', 'te']) {
    testWidgets('deleting the account confirms it, never expired ($lang)', (
      t,
    ) async {
      _phone(t);
      await t.runAsync(() => SgAppearance.instance.setLanguage(lang));
      await t.runAsync(
        () => TokenStore.writeTokens(accessToken: 'a', refreshToken: 'r'),
      );
      var deleted = false;
      final after = <String>[];
      final api = ApiService(
        client: MockClient((r) async {
          if (r.url.path.endsWith('/auth/me/delete/')) {
            deleted = true;
            return http.Response(jsonEncode({'status': 'success'}), 200);
          }
          if (deleted) after.add(r.url.path);
          return http.Response('{}', 401);
        }),
      );
      final auth = AuthProvider(apiService: api);
      final router = GoRouter(
        initialLocation: '/account',
        routes: [
          GoRoute(
            path: '/account',
            builder: (c, _) => Scaffold(
              body: TextButton(
                onPressed: () => confirmDeleteAccount(c, api: api),
                child: const Text('go'),
              ),
            ),
          ),
          GoRoute(
            path: '/login',
            builder: (_, s) => LoginScreen(
              sessionExpired: s.uri.queryParameters['expired'] == '1',
              accountDeleted: s.uri.queryParameters['deleted'] == '1',
            ),
          ),
        ],
      );
      final sub = goToLoginOnSessionEnd(router, beforeGo: auth.logout);
      addTearDown(sub.cancel);

      await t.pumpWidget(_app(router, lang, auth));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('account_delete_confirm')));
      for (var i = 0; i < 30; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 100));
      }

      expect(
        router.routerDelegate.currentConfiguration.uri.toString(),
        kLoginAccountDeleted,
      );
      expect(find.byKey(const Key('login_account_deleted')), findsOneWidget);
      expect(find.byKey(const Key('login_session_expired')), findsNothing);
      expect(
        find.text(lookupAppLocalizations(Locale(lang)).accountDeleted),
        findsOneWidget,
      );
      // Nothing is asked of the server once the account is gone.
      expect(after, isEmpty);
      expect(await t.runAsync(TokenStore.readAccessToken), isNull);
      await _save(t, 'r5-account-deleted-360x640-$lang');
    });

    testWidgets('the whole Delete account row takes the tap ($lang)', (
      t,
    ) async {
      _phone(t);
      var tapped = 0;
      final l = lookupAppLocalizations(Locale(lang));
      await t.pumpWidget(
        _app(
          _one(
            AccountView(
              title: l.menu,
              name: 'QA Rider',
              rows: const [],
              signOutLabel: l.accountSignOut,
              onSignOut: () {},
              deleteLabel: l.accountDelete,
              onDelete: () => tapped++,
            ),
          ),
          lang,
          null,
        ),
      );
      await t.pump();
      final row = t.getRect(find.byKey(const Key('account_delete')));
      await t.tapAt(Offset(row.right - 4, row.center.dy));
      expect(tapped, 1);
      expect(row.height, greaterThanOrEqualTo(48));
      await _save(t, 'r5-delete-row-360x640-$lang');
    });

    testWidgets('a deleted driver is no name ($lang)', (t) async {
      _phone(t);
      await t.runAsync(() => SgAppearance.instance.setLanguage(lang));
      final l = lookupAppLocalizations(Locale(lang));
      await t.pumpWidget(
        _app(
          _one(
            RideRatingPanel(
              tripId: '1',
              driverName: 'Your driver',
              onDone: (_) {},
            ),
          ),
          lang,
          null,
        ),
      );
      await t.pump();
      expect(find.text(l.howWasRide), findsOneWidget);
      expect(find.textContaining('Your?'), findsNothing);
      await _save(t, 'r6-rating-deleted-driver-360x640-$lang');
    });
  }

  test('"Your driver" and empty read as no name', () {
    expect(firstNameOf('Your driver'), '');
    expect(knownDriverName('  '), '');
    expect(firstNameOf('Asha Rao'), 'Asha');
  });

  test('Netbanking follows the language', () {
    for (final lang in ['te', 'hi', 'es']) {
      final l = lookupAppLocalizations(Locale(lang));
      expect(paymentMethodLabel(l, 'netbanking'), l.payNetbanking);
      expect(paymentMethodLabel(l, 'netbanking'), isNot('Netbanking'));
    }
  });
}
