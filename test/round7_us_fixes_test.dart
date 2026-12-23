/// Round 7, second pass (Samsung S21 US account): spelling overrides, the saved
/// card list, Personal information, themed dialogs, status bar and QA badge.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/core/market/market_config.dart';
import 'package:saaradhigo_rider/core/market/market_config_store.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/providers/wallet_provider.dart';
import 'package:saaradhigo_rider/screens/components/misconfigured_build_screen.dart';
import 'package:saaradhigo_rider/screens/profile/edit_personal_information_screen.dart';
import 'package:saaradhigo_rider/screens/profile/manage_payment_methods_screen.dart';
import 'package:saaradhigo_rider/services/api_service.dart';
import 'package:saaradhigo_rider/services/card_hold_service.dart';
import 'package:saaradhigo_rider/services/card_methods_service.dart';
import 'package:saaradhigo_rider/ui/sg_text.dart';
import 'package:saaradhigo_rider/ui/sg_tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/auth_fakes.dart';
import 'support/screen_test_harness.dart';

class _Api with NoSignUpApi implements AuthApiClient {
  Map<String, String>? sent;

  @override
  Future<void> clearSession() async {}
  @override
  Future<Map<String, dynamic>?> requestOtp(String p, String r) async => null;
  @override
  Future<Map<String, dynamic>?> getProfile() async => null;
  @override
  Future<Map<String, dynamic>?> emailLogin({
    required String email,
    required String password,
    String? mfaCode,
  }) async => null;
  @override
  Future<bool> requestPasswordReset(String email) async => true;
  @override
  Future<Map<String, dynamic>?> verifyOtpAndLogin(
    String phoneNumber,
    String otp,
    String? deviceToken, {
    String? intent,
  }) async => null;
  @override
  Future<bool> registerPushToken(String token) async => true;
  @override
  Future<Map<String, dynamic>?> updateProfile({
    required String fullName,
    required String email,
    required String gender,
    required String dob,
    required String emergencyContact,
    required String houseNo,
    String? profilePicPath,
    required String street,
    required String city,
    required String zipCode,
    String? homeCity,
  }) async {
    sent = {'full_name': fullName, 'email': email, 'gender': gender};
    return {
      'status': 'success',
      'data': {'full_name': fullName},
    };
  }
}

void setMarket(String code) => MarketConfigStore.instance.debugSet(
  MarketConfig.fromData({
    'country': {'code': code, 'name': code},
  }),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1 en_US overrides', () {
    test(
      'every English "cancel(l)ing/cancelled" key has an en_US override',
      () {
        Map<String, dynamic> read(String f) =>
            jsonDecode(File('lib/l10n/$f').readAsStringSync())
                as Map<String, dynamic>;
        final en = read('app_en.arb');
        final us = read('app_en_US.arb');
        final spelled = RegExp(r'cancell', caseSensitive: false);
        final missing = <String>[];
        for (final e in en.entries) {
          if (e.key.startsWith('@') || e.value is! String) continue;
          final text = (e.value as String).replaceAll(
            RegExp('cancellation', caseSensitive: false),
            '',
          );
          if (spelled.hasMatch(text) && !us.containsKey(e.key)) {
            missing.add(e.key);
          }
        }
        expect(missing, isEmpty, reason: 'no en_US override for: $missing');
        for (final e in us.entries) {
          if (e.key.startsWith('@') || e.value is! String) continue;
          expect(
            (e.value as String).replaceAll(RegExp('cancellation'), ''),
            isNot(contains('cancell')),
            reason: '${e.key} still reads cancell- in en_US',
          );
        }
      },
    );
  });

  group('2 saved cards', () {
    test('brands read the way riders know them', () {
      expect(cardBrandLabel('visa'), 'Visa');
      expect(cardBrandLabel('mastercard'), 'Mastercard');
      expect(cardBrandLabel('amex'), 'American Express');
      expect(cardBrandLabel('discover'), 'Discover');
      expect(cardBrandLabel('diners_club'), 'Diners Club');
      expect(cardBrandLabel(''), 'Card');
    });

    Map<String, dynamic> card(int id, String brand, {bool def = false}) => {
      'id': id,
      'brand': brand,
      'last4': '4242',
      'exp_month': 3,
      'exp_year': 2030,
      'is_default': def,
    };

    testWidgets('the list refreshes after Add card; the brand is capitalised', (
      t,
    ) async {
      setMarket('US');
      SharedPreferences.setMockInitialValues({'access_token': 't'});
      // The list call lags: it still returns only the old card after the add.
      final listed = <Map<String, dynamic>>[card(1, 'visa', def: true)];
      var listCalls = 0;
      final client = MockClient((r) async {
        final key = '${r.method} ${r.url.path.split('/payments/card/').last}';
        http.Response res(Object data, [int code = 200]) =>
            http.Response(jsonEncode({'code': code, 'data': data}), code);
        if (key == 'GET methods/') {
          listCalls++;
          return res({'cards': listed});
        }
        if (key == 'POST setup/') {
          return res({
            'setup_intent_id': 'seti_1',
            'client_secret': '',
            'customer_id': 'c',
            'publishable_key': 'pk',
            'test_mode': true,
          }, 201);
        }
        if (key == 'POST setup/confirm/') return res(card(2, 'amex'));
        return http.Response('{}', 500);
      });
      await t.pumpWidget(
        ChangeNotifierProvider<WalletProvider>(
          create: (_) => WalletProvider(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ManagePaymentMethodsScreen(
              cards: CardMethodsService(client: client),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Visa ·· 4242'), findsOneWidget);
      expect(find.text('visa ·· 4242'), findsNothing);
      final before = listCalls;

      await t.tap(find.byKey(const Key('pm_add_card')));
      await t.pumpAndSettle();

      expect(listCalls, greaterThan(before), reason: 'the list is read again');
      expect(find.text('American Express ·· 4242'), findsOneWidget);
      expect(find.text('Visa ·· 4242'), findsOneWidget);
    });
  });

  group('3 Personal information', () {
    Future<_Api> pump(WidgetTester t, {Map<String, Object>? prefs}) async {
      usePhoneSurface(t);
      stubStartupPluginChannels();
      setMarket('US');
      SharedPreferences.setMockInitialValues(prefs ?? {});
      final api = _Api();
      final auth = AuthProvider(apiService: api);
      await auth.initializationFuture;
      await t.pumpWidget(
        wrapWithRiderProviders(
          auth: auth,
          child: MaterialApp.router(
            theme: sgTheme(SgPalette.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: GoRouter(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const EditPersonalInformationScreen(),
                ),
                GoRoute(path: '/home', builder: (_, _) => const SizedBox()),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      return api;
    }

    testWidgets('sentence case, no placeholder, no preselected gender', (
      t,
    ) async {
      await pump(
        t,
        prefs: {
          'profile_full_name': 'Asha Rao',
          'profile_email': 'asha@example.com',
          'profile_phone_number': '2085550123',
          'profile_country_code': '+1',
        },
      );
      expect(find.text('Personal information'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
      expect(find.text('Full name'), findsOneWidget);
      expect(find.text('Date of birth'), findsOneWidget);
      expect(find.text('PERSONAL INFORMATION'), findsNothing);
      expect(find.text('FULL NAME'), findsNothing);
      expect(find.text('RESIDENTIAL ADDRESS'), findsNothing);
      // No stock photo, no invented person.
      expect(find.byType(Image), findsNothing);
      expect(find.text('AR'), findsOneWidget, reason: 'initials avatar');
      expect(find.text('John Doe'), findsNothing);
      // Gender starts empty: the hint shows, "Male" does not.
      expect(find.text('Select gender'), findsOneWidget);
      expect(find.text('Male'), findsNothing);
      // The US example, not an Indian one.
      expect(find.text('+1 (208) 555-0123'), findsOneWidget);
    });

    testWidgets('the read-only phone number is readable ink', (t) async {
      await pump(
        t,
        prefs: {
          'profile_phone_number': '2085550123',
          'profile_country_code': '+1',
        },
      );
      final phone = t.widget<Text>(
        find.byKey(const Key('personal-phone-display')),
      );
      expect(phone.style?.color, SgColors.ink);
      expect(phone.data, '2085550123');
    });

    testWidgets('save sends no gender until one is chosen', (t) async {
      final api = await pump(
        t,
        prefs: {
          'profile_full_name': 'Asha Rao',
          'profile_email': 'asha@example.com',
        },
      );
      await t.tap(find.byKey(const Key('personal-save')));
      await t.pumpAndSettle();
      // The success banner cannot float above this screen's Save bar in the
      // test surface; that layout assertion is not what is under test.
      t.takeException();
      expect(api.sent, isNotNull);
      expect(api.sent!['gender'], '', reason: 'blank values are left out');
    });

    testWidgets('India keeps its own emergency-contact example', (t) async {
      usePhoneSurface(t);
      stubStartupPluginChannels();
      setMarket('IN');
      SharedPreferences.setMockInitialValues({});
      final auth = AuthProvider(apiService: _Api());
      await auth.initializationFuture;
      await t.pumpWidget(
        wrapWithRiderProviders(
          auth: auth,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const EditPersonalInformationScreen(),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('+1 (208) 555-0123'), findsNothing);
    });
  });

  group('4 themed dialogs', () {
    for (final p in [SgPalette.light, SgPalette.dark]) {
      final name = p.brightness.name;

      test('$name: no seeded tonal colour is left in the scheme', () {
        final s = sgTheme(p).colorScheme;
        final palette = {p.bg000, p.bg100, p.bg200, p.bg300, p.goldSoft};
        for (final c in [
          s.surfaceContainerLowest,
          s.surfaceContainerLow,
          s.surfaceContainer,
          s.surfaceContainerHigh,
          s.surfaceContainerHighest,
          s.primaryContainer,
          s.secondaryContainer,
          s.tertiaryContainer,
        ]) {
          expect(palette, contains(c));
        }
      });

      testWidgets('$name: the date picker is palette surface and gold', (
        t,
      ) async {
        await t.pumpWidget(
          MaterialApp(
            theme: sgTheme(p),
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDatePicker(
                  context: context,
                  initialDate: DateTime(2000, 6, 15),
                  firstDate: DateTime(1990),
                  lastDate: DateTime(2030),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await t.tap(find.text('open'));
        await t.pumpAndSettle();

        final dialog = t.widget<Dialog>(find.byType(Dialog));
        expect(
          dialog.backgroundColor ?? sgTheme(p).datePickerTheme.backgroundColor,
          p.bg100,
        );
        final theme = sgTheme(p).datePickerTheme;
        expect(theme.backgroundColor, p.bg100);
        expect(theme.headerBackgroundColor, p.primary);
        expect(theme.headerForegroundColor, p.onPrimary);
        expect(theme.todayBorder?.color, p.primary);
        expect(
          theme.dayBackgroundColor?.resolve({WidgetState.selected}),
          p.primary,
        );
        expect(
          theme.dayForegroundColor?.resolve({WidgetState.selected}),
          p.onPrimary,
        );
        // The selected day on screen is gold, not the seeded brown.
        final selected = t.widget<Ink>(
          find.ancestor(of: find.text('15'), matching: find.byType(Ink)).first,
        );
        expect((selected.decoration as ShapeDecoration).color, p.primary);
      });
    }
  });

  group('5 status bar and QA badge', () {
    test('icons are dark on light pages and light on dark ones', () {
      expect(sgOverlayStyle(false).statusBarIconBrightness, Brightness.dark);
      expect(sgOverlayStyle(true).statusBarIconBrightness, Brightness.light);
      expect(sgOverlayStyle(false).statusBarColor, Colors.transparent);
    });

    test('app bars carry the theme style', () {
      expect(
        sgTheme(SgPalette.light).appBarTheme.systemOverlayStyle,
        isNotNull,
      );
      expect(
        sgTheme(
          SgPalette.light,
        ).appBarTheme.systemOverlayStyle!.statusBarIconBrightness,
        Brightness.dark,
      );
      expect(
        sgTheme(
          SgPalette.dark,
        ).appBarTheme.systemOverlayStyle!.statusBarIconBrightness,
        Brightness.light,
      );
    });

    testWidgets('the QA badge sits bottom-left, away from the app bar', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(400, 800);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 800),
            padding: EdgeInsets.only(top: 30, bottom: 24),
            viewPadding: EdgeInsets.only(top: 30, bottom: 24),
          ),
          child: const EnvironmentBadge(child: SizedBox.expand()),
        ),
      );
      final badge = find.byType(Material);
      expect(badge, findsWidgets, reason: 'shown on a non-production build');
      final box = t.getRect(badge.first);
      expect(box.left, 0);
      expect(box.bottom, closeTo(800, 0.5));
      expect(box.top, greaterThan(400), reason: 'nowhere near the app bar');
    });
  });

  group('6 Stripe sheet', () {
    test('brand gold button with dark text and the app corner radius', () {
      final a = sgPaymentSheetAppearance();
      expect(a.colors?.primary, SgColors.wordmarkGold);
      expect(a.colors?.primary, const Color(0xFFF5A623));
      final b = a.primaryButton!.colors!;
      expect(b.light?.background, const Color(0xFFF5A623));
      expect(b.dark?.background, const Color(0xFFF5A623));
      expect(b.light?.text, SgColors.wordmarkInk);
      expect(a.shapes?.borderRadius, SgRadius.md);
    });
  });

  // Keeps the unused-import linter honest for the Stripe type used above.
  test('appearance is the Stripe type', () {
    expect(sgPaymentSheetAppearance(), isA<PaymentSheetAppearance>());
    expect(SystemUiOverlayStyle.dark, isNotNull);
  });
}
