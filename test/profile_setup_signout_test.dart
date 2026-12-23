/// Profile setup after first sign-up has a way out: Sign out in the app-bar
/// menu, with a confirmation, then back to sign-in.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/core/market/market_config_store.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/screens/profile/profile_setup_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/screen_test_harness.dart' show stubStartupPluginChannels;

class _Auth extends AuthProvider {
  int logouts = 0;
  @override
  Future<void> logout() async => logouts++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    stubStartupPluginChannels();
  });

  Future<_Auth> pump(WidgetTester t) async {
    final store = MarketConfigStore();
    final auth = _Auth();
    final router = GoRouter(
      initialLocation: '/p',
      routes: [
        GoRoute(
          path: '/p',
          builder: (c, s) =>
              ProfileSetupScreen(marketStore: store, locate: () async => null),
        ),
        GoRoute(
          path: '/login',
          builder: (c, s) => const Scaffold(body: Text('SIGN_IN_SCREEN')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<MarketConfigStore>.value(value: store),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await t.pump();
    await t.pump();
    return auth;
  }

  testWidgets('cancel keeps the rider here; confirm signs out to sign-in', (
    t,
  ) async {
    final auth = await pump(t);
    await t.tap(find.byKey(const Key('signout_menu')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('signout_menu_item')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('signout_dialog')), findsOneWidget);
    await t.tap(find.byKey(const Key('signout_cancel')));
    await t.pumpAndSettle();
    expect(auth.logouts, 0);
    expect(find.text('SIGN_IN_SCREEN'), findsNothing);

    await t.tap(find.byKey(const Key('signout_menu')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('signout_menu_item')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('signout_confirm')));
    await t.pumpAndSettle();
    expect(auth.logouts, 1);
    expect(find.text('SIGN_IN_SCREEN'), findsOneWidget);
  });
}
