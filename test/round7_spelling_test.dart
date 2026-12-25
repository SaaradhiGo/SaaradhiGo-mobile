// Round 7: two Englishes, picked by the account's country. India reads
// "cancelled", the United States "canceled", on the same screen.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/l10n/current_strings.dart';
import 'package:saaradhigo_rider/screens/components/cancelled_overlay.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SgAppearance.instance.restore();
    SgAppearance.instance.setMarket('IN');
  });
  tearDown(() => SgAppearance.instance.setMarket('IN'));

  Future<void> pumpOverlay(WidgetTester tester, String country) async {
    SgAppearance.instance.setMarket(country);
    await tester.pumpWidget(
      MaterialApp(
        locale: SgAppearance.instance.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        home: const Stack(children: [CancelledOverlay()]),
      ),
    );
    await tester.pump();
  }

  testWidgets('an India account reads "Ride cancelled"', (tester) async {
    await pumpOverlay(tester, 'IN');
    expect(find.text('Ride cancelled'), findsOneWidget);
    expect(find.text('Ride canceled'), findsNothing);
  });

  testWidgets('a US account reads "Ride canceled"', (tester) async {
    await pumpOverlay(tester, 'US');
    expect(find.text('Ride canceled'), findsOneWidget);
    expect(find.text('Ride cancelled'), findsNothing);
  });

  test('locale follows the account country; other languages are untouched', () {
    expect(SgAppearance.localeFor('en', 'US'), const Locale('en', 'US'));
    expect(SgAppearance.localeFor('en', 'IN'), const Locale('en'));
    expect(SgAppearance.localeFor('en', null), const Locale('en'));
    expect(SgAppearance.localeFor('te', 'IN'), const Locale('te'));
  });

  test('strings without a context follow the market too', () {
    SgAppearance.instance.setMarket('US');
    expect(sgStringsNow().paymentCanceled, 'Payment canceled.');
    expect(sgStringsNow().msgRideCancelled, 'Ride was canceled.');
    SgAppearance.instance.setMarket('IN');
    expect(sgStringsNow().paymentCanceled, 'Payment cancelled.');
    expect(sgStringsNow().msgRideCancelled, 'Ride was cancelled.');
    expect(sgStringsNow().cancelWhyTitle, 'Why are you cancelling?');
  });

  test(
    'the app locale is Indian English by default and US English in the US',
    () {
      expect(SgAppearance.instance.locale, const Locale('en'));
      SgAppearance.instance.setMarket('US');
      expect(SgAppearance.instance.locale, const Locale('en', 'US'));
    },
  );
}
