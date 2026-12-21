/// The sign-in country picker: India (+91) or the United States (+1).
///
/// A fresh install used to build every number with the cached market (India),
/// so a US number could never sign in. Pinned here: which country a fresh
/// install starts on (SIM, then locale, then India), the number built for each
/// country, and that choosing a country switches the market.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/core/market/market_config_store.dart';
import 'package:saaradhigo_rider/core/market/sign_in_country.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/screens/auth/login_screen.dart';
import 'package:saaradhigo_rider/services/api_service.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Api implements AuthApiClient {
  String? requestedOtpPhone;

  @override
  Future<Map<String, dynamic>?> requestOtp(String phone, String role) async {
    requestedOtpPhone = phone;
    return {'status': 'success', 'data': {}};
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('default country', () {
    test('the SIM decides first', () {
      expect(
        defaultSignInCountry(simIso: 'us', localeCountry: 'IN'),
        SignInCountry.usa,
      );
      expect(
        defaultSignInCountry(simIso: 'in', localeCountry: 'US'),
        SignInCountry.india,
      );
    });

    test('no SIM: the device locale decides', () {
      expect(defaultSignInCountry(localeCountry: 'US'), SignInCountry.usa);
      expect(
        defaultSignInCountry(simIso: '', localeCountry: 'US'),
        SignInCountry.usa,
      );
      expect(defaultSignInCountry(localeCountry: 'IN'), SignInCountry.india);
    });

    test('no SIM: the network country decides before the locale', () {
      expect(
        defaultSignInCountry(networkIso: 'us', localeCountry: 'IN'),
        SignInCountry.usa,
      );
      expect(
        defaultSignInCountry(simIso: '', networkIso: 'in', localeCountry: 'US'),
        SignInCountry.india,
      );
    });

    test('SIM over network over locale', () {
      expect(
        defaultSignInCountry(
          simIso: 'in',
          networkIso: 'us',
          localeCountry: 'US',
        ),
        SignInCountry.india,
      );
      expect(
        defaultSignInCountry(
          simIso: 'gb',
          networkIso: 'us',
          localeCountry: 'US',
        ),
        SignInCountry.india,
      );
    });

    test('empty answers and other countries are India', () {
      expect(
        defaultSignInCountry(simIso: '', networkIso: ' ', localeCountry: ''),
        SignInCountry.india,
      );
      expect(
        defaultSignInCountry(networkIso: 'de', localeCountry: 'US'),
        SignInCountry.india,
      );
    });

    test(
      'the lookup is injected; a missing channel falls back to locale',
      () async {
        expect(
          await resolveSignInCountry(
            sim: () async => 'us',
            network: () async => 'in',
            localeCountry: 'IN',
          ),
          SignInCountry.usa,
        );
        expect(
          await resolveSignInCountry(
            sim: () async => null,
            network: () async => 'us',
            localeCountry: 'IN',
          ),
          SignInCountry.usa,
        );
        // The real lookups: no platform channel in a test, so null, so locale.
        expect(
          await resolveSignInCountry(localeCountry: 'US'),
          SignInCountry.usa,
        );
        expect(
          await resolveSignInCountry(localeCountry: 'FR'),
          SignInCountry.india,
        );
      },
    );

    test('anything else, or nothing, is India', () {
      expect(
        defaultSignInCountry(simIso: 'gb', localeCountry: 'US'),
        SignInCountry.india,
      );
      expect(defaultSignInCountry(localeCountry: 'FR'), SignInCountry.india);
      expect(defaultSignInCountry(), SignInCountry.india);
    });
  });

  group('number built per country', () {
    test('India is +91 and ten digits, as before', () {
      expect(SignInCountry.india.phoneFor('9876543210'), '+919876543210');
    });

    test('the United States is +1 and ten digits', () {
      expect(SignInCountry.usa.phoneFor('2025550123'), '+12025550123');
    });
  });

  group('the sign-in screen', () {
    late _Api api;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await SgAppearance.instance.restore();
      MarketConfigStore.instance.debugSet(
        MarketConfigStore.instance.current,
        from: 'built-in',
      );
      api = _Api();
    });

    Future<void> pump(WidgetTester tester, SignInCountry start) async {
      final view =
          TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
      view.physicalSize = const Size(1200, 3000);
      view.devicePixelRatio = 1.0;
      addTearDown(() {
        view.resetPhysicalSize();
        view.resetDevicePixelRatio();
      });
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => LoginScreen(countryResolver: () async => start),
          ),
          GoRoute(
            path: '/otp',
            builder: (_, _) => const Scaffold(body: Text('OTP')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<MarketConfigStore>.value(
              value: MarketConfigStore.instance,
            ),
            ChangeNotifierProvider<AuthProvider>(
              create: (_) => AuthProvider(apiService: api),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// Opens the country sheet from the prefix and taps a country.
    Future<void> choose(WidgetTester tester, String iso) async {
      await tester.tap(find.byKey(const Key('login_country_prefix')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('login_country_$iso')));
      await tester.pumpAndSettle();
    }

    Future<void> send(WidgetTester tester, String digits) async {
      await tester.enterText(find.byType(TextField).first, digits);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }

    testWidgets('the prefix opens a sheet with exactly India and United '
        'States, and no country buttons sit on the page', (tester) async {
      await pump(tester, SignInCountry.india);
      expect(find.byKey(const Key('login_country_in')), findsNothing);
      expect(find.text('+91'), findsOneWidget);
      await tester.tap(find.byKey(const Key('login_country_prefix')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login_country_in')), findsOneWidget);
      expect(find.byKey(const Key('login_country_us')), findsOneWidget);
      expect(find.text('India +91'), findsOneWidget);
      expect(find.text('United States +1'), findsOneWidget);
    });

    testWidgets('India: the OTP is asked for +91XXXXXXXXXX', (tester) async {
      await pump(tester, SignInCountry.india);
      await send(tester, '9876543210');
      expect(api.requestedOtpPhone, '+919876543210');
    });

    testWidgets('a US default builds +1XXXXXXXXXX', (tester) async {
      await pump(tester, SignInCountry.usa);
      expect(find.text('+1'), findsOneWidget);
      await send(tester, '2025550123');
      expect(api.requestedOtpPhone, '+12025550123');
    });

    testWidgets('picking USA on a fresh install signs in with a US number', (
      tester,
    ) async {
      await pump(tester, SignInCountry.india);
      await choose(tester, 'us');
      expect(find.text('+1'), findsOneWidget);
      await send(tester, '2025550123');
      expect(api.requestedOtpPhone, '+12025550123');
    });

    testWidgets('picking a country is never undone by the SIM answer', (
      tester,
    ) async {
      // The resolver answers late (a slow platform call); the rider has
      // already chosen USA by then.
      await tester.binding.setSurfaceSize(const Size(1200, 3000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final late = Future<SignInCountry>.delayed(
        const Duration(milliseconds: 1500),
        () => SignInCountry.india,
      );
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => LoginScreen(countryResolver: () => late),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<MarketConfigStore>.value(
              value: MarketConfigStore.instance,
            ),
            ChangeNotifierProvider<AuthProvider>(
              create: (_) => AuthProvider(apiService: api),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byKey(const Key('login_country_prefix')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('login_country_us')));
      await tester.pumpAndSettle();
      // Now the late SIM answer arrives; it must not undo the choice.
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('+1'), findsOneWidget);
    });

    testWidgets('picking a country switches the app market', (tester) async {
      await pump(tester, SignInCountry.india);
      // Offline in tests: the fetch fails and the store keeps its config, but
      // the country is remembered for the next refresh.
      await choose(tester, 'us');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(MarketConfigStore.countryKey), 'US');
      await choose(tester, 'in');
      expect(prefs.getString(MarketConfigStore.countryKey), 'IN');
      expect(MarketConfigStore.instance.current.countryCode, 'IN');
    });
  });
}
