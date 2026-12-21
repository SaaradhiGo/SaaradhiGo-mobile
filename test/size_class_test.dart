// The size class (width x usable height) and what follows from it.
//
// * The class function over a width x height matrix, short and tablet cases.
// * SgSizeScope recomputes it when the window changes (rotation, split
//   screen, a fold).
// * The sign-in screen: the SMS consent line only for +1, no overflow at
//   360x640 with the system font at 1.3x, translated labels.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/core/market/sign_in_country.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/screens/auth/login_screen.dart';
import 'package:saaradhigo_rider/ui/choose_ride_sheet.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';
import 'package:saaradhigo_rider/ui/sg_layout.dart';
import 'package:saaradhigo_rider/ui/sg_text.dart';
import 'package:saaradhigo_rider/ui/sg_tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/rider_ui_fixtures.dart';

SgLayout _at(double w, double h, [EdgeInsets insets = EdgeInsets.zero]) =>
    SgLayout.fromWindow(Size(w, h), insets);

void main() {
  setUpAll(loadSgFonts);
  group('size class from width and usable height', () {
    test('width classes', () {
      expect(_at(320, 700).widthClass, SgWidthClass.compact);
      expect(_at(359, 800).widthClass, SgWidthClass.compact);
      expect(_at(360, 800).widthClass, SgWidthClass.regular);
      expect(_at(411, 800).widthClass, SgWidthClass.regular);
      expect(_at(412, 915).widthClass, SgWidthClass.large);
      expect(_at(599, 900).widthClass, SgWidthClass.large);
      expect(_at(600, 960).widthClass, SgWidthClass.tablet);
    });

    test('a tablet is the shortest side, in either orientation', () {
      expect(_at(960, 600).tablet, isTrue);
      expect(_at(960, 600).widthClass, SgWidthClass.tablet);
      // A wide but short phone in landscape is not a tablet.
      expect(_at(852, 393).tablet, isFalse);
    });

    test('short is usable height under 700, after the system insets', () {
      expect(_at(360, 640).short, isTrue);
      expect(_at(393, 852).short, isFalse);
      expect(_at(393, 740).short, isFalse);
      // 740 tall with 24 + 48 of bars is 668 usable.
      expect(
        _at(393, 740, const EdgeInsets.fromLTRB(0, 24, 0, 48)).short,
        isTrue,
      );
      expect(_at(393, 700).short, isFalse);
      expect(_at(393, 699).short, isTrue);
    });

    test('short tightens spacing and shrinks the badge; tablet opens up', () {
      final tall = _at(393, 852);
      final short = _at(360, 640);
      final tablet = _at(600, 960);
      expect(short.spaceFactor, lessThan(tall.spaceFactor));
      expect(tablet.spaceFactor, greaterThan(tall.spaceFactor));
      expect(short.wordmarkSize, lessThan(tall.wordmarkSize));
      expect(tablet.wordmarkSize, greaterThan(tall.wordmarkSize));
      expect(short.heroSize, lessThan(tall.heroSize));
      expect(tablet.maxContentWidth, 560);
      expect(tall.maxContentWidth, double.infinity);
      for (final l in [tall, short, tablet]) {
        expect(l.buttonHeight, greaterThanOrEqualTo(48));
      }
    });

    test('text steps: 0.92 / 1.0 / 1.06 (412+) / 1.12 (tablet)', () {
      expect(_at(320, 640).textScale, 0.92);
      expect(_at(393, 852).textScale, 1.0);
      expect(_at(412, 915).textScale, 1.06);
      expect(_at(600, 960).textScale, 1.12);
    });

    test('a tablet in landscape (short) does not tighten below 1.0', () {
      expect(_at(960, 600).spaceFactor, 1.0);
    });
  });

  group('SgSizeScope follows the window', () {
    testWidgets('class and spacing update when the size changes', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(393, 852);
      await tester.pumpWidget(
        MaterialApp(
          home: SgSizeScope(
            child: Builder(
              builder: (c) =>
                  Text('${SgLayout.of(c).widthClass}|${SgSpace.s4}'),
            ),
          ),
        ),
      );
      expect(find.text('SgWidthClass.regular|16.0'), findsOneWidget);
      expect(SgLayout.current.short, isFalse);

      tester.view.physicalSize = const Size(360, 640);
      await tester.pump();
      expect(SgLayout.current.short, isTrue);
      expect(find.text('SgWidthClass.regular|12.0'), findsOneWidget);

      tester.view.physicalSize = const Size(600, 960);
      await tester.pump();
      expect(SgLayout.current.tablet, isTrue);
      expect(SgText.scale, 1.12);
      expect(find.text('SgWidthClass.tablet|20.0'), findsOneWidget);

      // Rotation to landscape on the tablet: still a tablet, now short.
      tester.view.physicalSize = const Size(960, 600);
      await tester.pump();
      expect(SgLayout.current.tablet, isTrue);
      expect(SgLayout.current.short, isTrue);
    });
  });

  group('sign-in', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await SgAppearance.instance.restore();
    });

    Future<void> pumpLogin(
      WidgetTester tester, {
      required Size size,
      double textScale = 1.0,
      SignInCountry country = SignInCountry.india,
      double keyboard = 0,
    }) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      tester.view.viewPadding = tester.view.padding;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
          child: MaterialApp(
            theme: sgTheme(SgPalette.light),
            locale: SgAppearance.instance.locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: SgSizeScope(child: child!),
            ),
            home: LoginScreen(countryResolver: () async => country),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the SMS consent line shows only for +1', (tester) async {
      await pumpLogin(tester, size: const Size(393, 852));
      expect(find.byKey(const Key('login_sms_consent')), findsNothing);

      await tester.tap(find.byKey(const Key('login_country_prefix')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('login_country_us')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login_sms_consent')), findsOneWidget);

      await tester.tap(find.byKey(const Key('login_country_prefix')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('login_country_in')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login_sms_consent')), findsNothing);
    });

    testWidgets('360x640 at 1.3x system font: first launch has no overflow', (
      tester,
    ) async {
      await pumpLogin(
        tester,
        size: const Size(360, 640),
        textScale: 1.3,
        country: SignInCountry.usa,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('login_language_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('login_tab_email')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    for (final lang in ['en', 'te']) {
      testWidgets('360x640 with a 300dp keyboard ($lang): the number field and '
          'Continue are both fully visible and do not overlap', (tester) async {
        SharedPreferences.setMockInitialValues({SgAppearance.localeKey: lang});
        await SgAppearance.instance.restore();
        await pumpLogin(
          tester,
          size: const Size(360, 640),
          country: SignInCountry.india,
          keyboard: 300,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        const visibleBottom = 640.0 - 300;
        final field = tester.getRect(
          find
              .ancestor(
                of: find.byType(TextField).first,
                matching: find.byType(Container),
              )
              .first,
        );
        final button = tester.getRect(find.byKey(const Key('login_submit')));
        final title = tester.getRect(
          find.text(lookupAppLocalizations(Locale(lang)).signInHeading),
        );
        // The heading is never half-cut by the scroll position.
        expect(title.top, greaterThanOrEqualTo(24));
        expect(field.top, greaterThanOrEqualTo(0));
        expect(field.bottom, lessThanOrEqualTo(visibleBottom));
        expect(button.top, greaterThanOrEqualTo(0));
        expect(button.bottom, lessThanOrEqualTo(visibleBottom));
        expect(field.bottom, lessThanOrEqualTo(button.top));
        expect(tester.takeException(), isNull);
        await SgAppearance.instance.setLanguage('en');
      });
    }

    testWidgets('+1 with the consent line, keyboard open at 360x640 and 1.3x '
        'font: the number field and Continue are both visible', (tester) async {
      SharedPreferences.setMockInitialValues({SgAppearance.localeKey: 'en'});
      await SgAppearance.instance.restore();
      await pumpLogin(
        tester,
        size: const Size(360, 640),
        textScale: 1.3,
        country: SignInCountry.usa,
        keyboard: 300,
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('login_sms_consent')), findsOneWidget);
      final field = tester.getRect(find.byType(TextField).first);
      final button = tester.getRect(find.byKey(const Key('login_submit')));
      expect(field.top, greaterThanOrEqualTo(0));
      expect(field.bottom, lessThanOrEqualTo(button.top));
      expect(button.bottom, lessThanOrEqualTo(340));
    });

    testWidgets('Telugu, 360x640, 1.3x font, keyboard open: Continue is fully '
        'visible above the keyboard and the number field keeps its room', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({SgAppearance.localeKey: 'te'});
      await SgAppearance.instance.restore();
      await pumpLogin(
        tester,
        size: const Size(360, 640),
        textScale: 1.3,
        country: SignInCountry.usa,
        keyboard: 300,
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final button = tester.getRect(find.byKey(const Key('login_submit')));
      expect(button.top, greaterThanOrEqualTo(0));
      expect(button.bottom, lessThanOrEqualTo(640.0 - 300));
      expect(button.left, greaterThanOrEqualTo(0));
      expect(button.right, lessThanOrEqualTo(360));
      await SgAppearance.instance.setLanguage('en');
    });

    testWidgets('1.3x font on 360 wide: the prefix scales down and the number '
        'field keeps at least half the row', (tester) async {
      await pumpLogin(
        tester,
        size: const Size(360, 640),
        textScale: 1.3,
        country: SignInCountry.usa,
      );
      expect(tester.takeException(), isNull);
      final prefix = tester.getRect(
        find.byKey(const Key('login_country_prefix')),
      );
      final field = tester.getRect(find.byType(TextField).first);
      expect(prefix.width, lessThan(140));
      expect(field.width, greaterThan(150));
    });

    testWidgets('the number field takes digits only, at most ten', (
      tester,
    ) async {
      await pumpLogin(tester, size: const Size(393, 852));
      await tester.enterText(find.byType(TextField).first, '98a-76 5432109999');
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '9876543210',
      );
    });

    testWidgets('keyboard opening on a shown sign-in scrolls the field into '
        'view', (tester) async {
      SharedPreferences.setMockInitialValues({SgAppearance.localeKey: 'en'});
      await SgAppearance.instance.restore();
      await pumpLogin(tester, size: const Size(360, 640));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      final field = tester.getRect(
        find
            .ancestor(
              of: find.byType(TextField).first,
              matching: find.byType(Container),
            )
            .first,
      );
      final button = tester.getRect(find.byKey(const Key('login_submit')));
      expect(field.bottom, lessThanOrEqualTo(button.top));
      expect(button.bottom, lessThanOrEqualTo(340));
    });

    testWidgets(
      'a keyboard that keeps opening (100 to 300dp in steps) ends with '
      'the field and Continue visible, also after a mode switch',
      (tester) async {
        SharedPreferences.setMockInitialValues({SgAppearance.localeKey: 'en'});
        await SgAppearance.instance.restore();
        await pumpLogin(tester, size: const Size(360, 640));
        for (final inset in [100.0, 150.0, 200.0, 250.0, 300.0]) {
          tester.view.viewInsets = FakeViewPadding(bottom: inset);
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        void expectBoth() {
          final field = tester.getRect(
            find
                .ancestor(
                  of: find.byType(TextField).first,
                  matching: find.byType(Container),
                )
                .first,
          );
          final button = tester.getRect(find.byKey(const Key('login_submit')));
          expect(field.top, greaterThanOrEqualTo(24));
          expect(field.bottom, lessThanOrEqualTo(button.top));
          expect(button.bottom, lessThanOrEqualTo(340));
        }

        expectBoth();
        // Switching to email while the keyboard is up changes the form height.
        await tester.ensureVisible(find.byKey(const Key('login_tab_email')));
        await tester.tap(find.byKey(const Key('login_tab_email')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        expectBoth();
      },
    );

    testWidgets('sign-in labels are translated, not hard-coded English', (
      tester,
    ) async {
      await SgAppearance.instance.setLanguage('te');
      await pumpLogin(tester, size: const Size(393, 852));
      expect(find.text('PHONE NUMBER'), findsNothing);
      expect(find.text('ఫోన్ నంబర్'), findsNothing);
      expect(
        find.text(
          AppLocalizations.of(
            tester.element(find.byType(LoginScreen)),
          ).signInHeading,
        ),
        findsOneWidget,
      );
      await SgAppearance.instance.setLanguage('en');
    });
  });

  group('tablet map split', () {
    for (final size in const [Size(600, 960), Size(800, 1280)]) {
      testWidgets(
        '${size.width.toInt()}x${size.height.toInt()}: map is full width, sheet centred at 560',
        (tester) async {
          addTearDown(tester.view.reset);
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = size;
          await tester.pumpWidget(
            MaterialApp(
              home: SgSizeScope(
                child: SgMapSplit(
                  map: const SizedBox.expand(key: Key('map')),
                  sheet: const SizedBox(
                    key: Key('sheet'),
                    height: 200,
                    width: double.infinity,
                  ),
                ),
              ),
            ),
          );
          final map = tester.getRect(find.byKey(const Key('map')));
          expect(map.width, size.width);
          expect(map.height, size.height);
          final sheet = tester.getRect(find.byKey(const Key('sheet')));
          expect(sheet.width, lessThanOrEqualTo(560));
          expect(sheet.center.dx, closeTo(size.width / 2, 0.5));
        },
      );
    }

    testWidgets('600x960: a readable-width sheet sits on the bottom edge '
        '(above the nav padding), centred', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(600, 960);
      await tester.pumpWidget(
        MaterialApp(
          home: SgSizeScope(
            child: Stack(
              children: [
                const Positioned.fill(child: SizedBox(key: Key('map'))),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 84),
                    child: SgReadableWidth(
                      child: const SizedBox(key: Key('sheet'), height: 300),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final sheet = tester.getRect(find.byKey(const Key('sheet')));
      expect(sheet.bottom, 960 - 84);
      expect(sheet.width, lessThanOrEqualTo(560));
      expect(sheet.center.dx, closeTo(300, 0.5));
    });
  });

  testWidgets(
    'booking sheet at 360x640 with 1.3x system font: the list scrolls, the '
    'last card is reachable above the footer, Book is visible and tappable',
    (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 640);
      var booked = 0;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: SgSizeScope(
            child: Scaffold(
              body: Column(
                children: [
                  const Spacer(flex: 30),
                  Expanded(
                    flex: 70,
                    child: ChooseRideSheet(
                      options: RideOption.fromEstimates(
                        fourClasses(higher: true),
                      ),
                      selectedType: 'sedan',
                      onSelect: (_) {},
                      onConfirm: () => booked++,
                      paymentLabel: 'Cash',
                      onChangePayment: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scrollable = find.descendant(
        of: find.byType(SgFadingList),
        matching: find.byType(Scrollable),
      );
      final book = find.byKey(const Key('choose_book'));
      final bookRect = tester.getRect(book);
      expect(bookRect.top, greaterThanOrEqualTo(0));
      expect(bookRect.bottom, lessThanOrEqualTo(640));
      final last = find.byKey(const Key('ride_row_suv'));
      await tester.scrollUntilVisible(last, 80, scrollable: scrollable);
      await tester.pumpAndSettle();
      final row = tester.getRect(last);
      final footerTop = [
        for (final k in ['choose_demand', 'choose_payment', 'choose_book'])
          if (find.byKey(Key(k)).evaluate().isNotEmpty)
            tester.getRect(find.byKey(Key(k))).top,
      ].reduce((a, b) => a < b ? a : b);
      expect(row.top, greaterThanOrEqualTo(0));
      expect(row.bottom, lessThanOrEqualTo(footerTop));
      expect(tester.getRect(book), bookRect);
      await tester.tap(book);
      expect(booked, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'booking sheet on a short screen: the list scrolls, the footer is '
    'pinned, the last card is reachable above it',
    (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 640);
      await tester.pumpWidget(
        MaterialApp(
          home: SgSizeScope(
            child: Scaffold(
              body: Column(
                children: [
                  const Spacer(flex: 40),
                  Expanded(
                    flex: 60,
                    child: ChooseRideSheet(
                      options: RideOption.fromEstimates(
                        fourClasses(higher: true),
                      ),
                      selectedType: 'sedan',
                      onSelect: (_) {},
                      onConfirm: () {},
                      paymentLabel: 'Cash',
                      onChangePayment: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      double footerTop() => [
        for (final k in ['choose_demand', 'choose_payment', 'choose_book'])
          if (find.byKey(Key(k)).evaluate().isNotEmpty)
            tester.getRect(find.byKey(Key(k))).top,
      ].reduce((a, b) => a < b ? a : b);
      final bookBefore = tester.getRect(find.byKey(const Key('choose_book')));
      final last = find.byKey(const Key('ride_row_suv'));
      await tester.scrollUntilVisible(
        last,
        80,
        scrollable: find.descendant(
          of: find.byType(SgFadingList),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      final row = tester.getRect(last);
      expect(row.bottom, lessThanOrEqualTo(footerTop()));
      expect(row.top, greaterThanOrEqualTo(0));
      // The footer did not move while the list scrolled.
      expect(tester.getRect(find.byKey(const Key('choose_book'))), bookBefore);
      expect(tester.takeException(), isNull);
    },
  );
}
