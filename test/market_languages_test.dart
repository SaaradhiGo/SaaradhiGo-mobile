// J4 (owner, 20 Dec): languages follow the market. India offers Telugu,
// Hindi and English; the United States English and Spanish. The default is
// the phone's language when the market offers it, else English; a saved
// choice wins only where the market offers it.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:saaradhigo_rider/core/market/market_dates.dart';
import 'package:saaradhigo_rider/core/market/sign_in_country.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/screens/auth/login_screen.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';

Future<SgAppearance> _restore({
  String? saved,
  required String system,
  required String market,
}) async {
  SharedPreferences.setMockInitialValues({SgAppearance.localeKey: ?saved});
  final a = SgAppearance.instance;
  await a.restore(await SharedPreferences.getInstance(), system, market);
  return a;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the lists: India te/hi/en, US en/es, anything else India', () {
    expect(SgAppearance.languagesFor('IN'), ['te', 'hi', 'en']);
    expect(SgAppearance.languagesFor('US'), ['en', 'es']);
    expect(SgAppearance.languagesFor('GB'), ['te', 'hi', 'en']);
    expect(SgAppearance.languagesFor(null), ['te', 'hi', 'en']);
  });

  test('default: the phone language if the market offers it, else '
      'English', () async {
    expect((await _restore(system: 'te', market: 'IN')).language, 'te');
    expect((await _restore(system: 'hi', market: 'IN')).language, 'hi');
    expect((await _restore(system: 'es', market: 'IN')).language, 'en');
    expect((await _restore(system: 'es', market: 'US')).language, 'es');
    expect((await _restore(system: 'te', market: 'US')).language, 'en');
    expect((await _restore(system: 'fr', market: 'US')).language, 'en');
  });

  test('a saved choice wins only where the market offers it, and comes back '
      'when it does again', () async {
    final a = await _restore(saved: 'te', system: 'en', market: 'IN');
    expect(a.language, 'te');
    a.setMarket('US');
    expect(a.language, 'en');
    a.setMarket('IN');
    expect(a.language, 'te');

    final us = await _restore(saved: 'te', system: 'es', market: 'US');
    expect(us.language, 'es');
  });

  test('a language the market does not offer cannot be picked', () async {
    final a = await _restore(system: 'en', market: 'US');
    await a.setLanguage('te');
    expect(a.language, 'en');
    await a.setLanguage('es');
    expect(a.language, 'es');
  });

  test('trip dates follow Spanish', () async {
    await initializeDateFormatting('es');
    final d = DateTime(2026, 12, 14, 19, 30);
    final es = const MarketDates(isUs: true, language: 'es');
    expect(es.date(d), '14 dic 2026');
    expect(es.monthYear(d), 'diciembre de 2026');
    final en = const MarketDates(isUs: true, language: 'en');
    expect(en.date(d), 'Dec 14, 2026');
  });

  Future<void> pumpLogin(WidgetTester tester, SignInCountry country) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = AuthProvider();
    await auth.initializationFuture;
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: SgAppearanceScope(
          builder: (context, a) => MaterialApp(
            locale: a.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: LoginScreen(countryResolver: () async => country),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<List<String>> sheetLanguages(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('login_language_button')));
    await tester.pumpAndSettle();
    final shown = [
      for (final code in SgAppearance.supportedLanguages)
        if (find.byKey(Key('choice_$code')).evaluate().isNotEmpty) code,
    ];
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    return shown;
  }

  testWidgets('in Telugu, switching the country to the US turns the app to '
      'English and the globe sheet offers English and Español only', (
    tester,
  ) async {
    await _restore(saved: 'te', system: 'te', market: 'IN');
    await pumpLogin(tester, SignInCountry.india);
    expect(SgAppearance.instance.language, 'te');
    expect(await sheetLanguages(tester), ['te', 'hi', 'en']);

    await tester.tap(find.byKey(const Key('login_country_prefix')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login_country_us')));
    await tester.pumpAndSettle();

    expect(SgAppearance.instance.market, 'US');
    expect(SgAppearance.instance.language, 'en');
    expect(find.text('Enter your mobile number'), findsOneWidget);
    expect(find.text('Msg & data rates may apply.'), findsOneWidget);
    expect(await sheetLanguages(tester), ['en', 'es']);

    // Español from the sheet: the screen reads in Spanish.
    await tester.tap(find.byKey(const Key('login_language_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('choice_es')));
    await tester.pumpAndSettle();
    expect(SgAppearance.instance.language, 'es');
    expect(find.text('Explorar primero'), findsOneWidget);
    expect(find.text('Crear cuenta'), findsOneWidget);

    // Back to India: the saved Spanish is not offered there, so the phone's
    // Telugu is.
    await tester.tap(find.byKey(const Key('login_country_prefix')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login_country_in')));
    await tester.pumpAndSettle();
    expect(SgAppearance.instance.language, 'te');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a US SIM on a Spanish phone starts in Spanish', (tester) async {
    await _restore(system: 'es', market: 'IN');
    await pumpLogin(tester, SignInCountry.usa);
    expect(SgAppearance.instance.language, 'es');
    expect(find.text('Ingresa tu número de celular'), findsWidgets);
  });
}
