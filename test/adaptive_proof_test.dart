// Screenshot proof for the adaptive layout. Skipped unless PROOF_DIR is set, so
// CI never runs it:
//
//   PROOF_DIR=C:/.../adaptive-proof/rider flutter test test/adaptive_proof_test.dart
//
// Renders the real sign-in screen and the real home / booking / trip / receipt
// widgets with fixture data at each device size (and the 1.3x system font),
// in English and Telugu, and writes PNGs to PROOF_DIR/<device>/<screen>-<lang>.png.
// The map is the placeholder provider (a flat tile), not live tiles.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:latlong2/latlong.dart';
import 'package:saaradhigo_rider/core/maps/placeholder_maps_provider.dart';
import 'package:saaradhigo_rider/core/maps/sg_map.dart';
import 'package:saaradhigo_rider/core/market/market_config.dart';
import 'package:saaradhigo_rider/core/market/market_config_store.dart';
import 'package:saaradhigo_rider/core/market/sign_in_country.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/screens/components/misconfigured_build_screen.dart';
import 'package:saaradhigo_rider/screens/auth/login_screen.dart';
import 'package:saaradhigo_rider/screens/auth/sign_up_details_screen.dart';
import 'package:saaradhigo_rider/navigation/auth_gate.dart';
import 'package:saaradhigo_rider/ui/choose_ride_sheet.dart';
import 'package:saaradhigo_rider/ui/home_sheet.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';
import 'package:saaradhigo_rider/ui/sg_layout.dart';
import 'package:saaradhigo_rider/ui/sg_text.dart';
import 'package:saaradhigo_rider/ui/sg_tokens.dart';
import 'package:saaradhigo_rider/ui/sg_widgets.dart';
import 'package:saaradhigo_rider/ui/trip_t2_widgets.dart';
import 'package:saaradhigo_rider/ui/trip_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/rider_ui_fixtures.dart';

const _usMarket = MarketConfig(
  countryCode: 'US',
  countryName: 'United States',
  callingCode: '1',
  currency: CurrencyConfig(code: 'USD', symbol: r'$'),
  distanceUnit: 'mi',
  emergency: EmergencyConfig(number: '911', label: 'Emergency services'),
  nationalNumberLengths: [10],
  cities: [],
);

final String? _dir = Platform.environment['PROOF_DIR'];

/// PROOF_ONLY=signin renders only the sign-in set (to signin-v2/), skipping
/// every other screen.
final bool _signinOnly = Platform.environment['PROOF_ONLY'] == 'signin';
final bool _skipAll = _dir == null || _signinOnly;

class _Device {
  const _Device(this.name, this.w, this.h, [this.font = 1.0]);
  final String name;
  final double w, h;
  final double font;
  bool get tablet => w < h ? w >= 600 : h >= 600;
}

const _devices = [
  _Device('360x640', 360, 640),
  _Device('393x852', 393, 852),
  _Device('412x915', 412, 915),
  _Device('600x960-tablet', 600, 960),
  _Device('393x852-font1.3x', 393, 852, 1.3),
];

const _tabletMap = SgMap(
  provider: PlaceholderMapsProvider(),
  initialCenter: LatLng(17.44, 78.38),
);

List<SavedChipData> _chips(
  AppLocalizations l,
  String Function(String, String) tr,
) => [
  SavedChipData(label: l.navHome, icon: SgIcons.home, onTap: () {}),
  SavedChipData(label: l.savedWork, icon: SgIcons.work, onTap: () {}),
  SavedChipData(label: tr('RGIA Airport', 'విమానాశ్రయం'), onTap: () {}),
];

List<RecentPlaceData> _recents(String Function(String, String) tr) => [
  RecentPlaceData(
    name: tr('Inorbit Mall', 'ఇన్‌ఆర్బిట్ మాల్'),
    address: tr('Madhapur, Hyderabad', 'మాదాపూర్, హైదరాబాద్'),
    distance: tr('4.2 km', '4.2 కి.మీ'),
    onTap: () {},
  ),
  RecentPlaceData(
    name: tr('Charminar', 'చార్మినార్'),
    address: tr('Old City, Hyderabad', 'పాత నగరం, హైదరాబాద్'),
    distance: tr('18 km', '18 కి.మీ'),
    onTap: () {},
  ),
];

const _topBar = 24.0;
const _bottomBar = 24.0;

Widget _wrap(Widget child, String lang, double font, {bool badge = false}) =>
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: sgTheme(SgPalette.light),
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(font)),
          child: SgSizeScope(child: badge ? EnvironmentBadge(child: c!) : c!),
        ),
        home: child is LoginScreen || child is SignUpDetailsScreen
            ? child
            : Scaffold(backgroundColor: SgColors.bg000, body: child),
      ),
    );

void main() {
  setUpAll(loadSgFonts);

  Future<void> shot(
    WidgetTester tester,
    _Device d,
    String screen,
    String lang,
    Widget Function() build, {
    double keyboard = 0,
    Future<void> Function()? after,
    bool badge = false,
  }) async {
    const dpr = 2.0;
    tester.view.devicePixelRatio = dpr;
    tester.view.physicalSize = Size(d.w * dpr, d.h * dpr);
    tester.view.padding = const FakeViewPadding(
      top: _topBar * dpr,
      bottom: _bottomBar * dpr,
    );
    tester.view.viewPadding = tester.view.padding;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard * dpr);
    addTearDown(tester.view.reset);
    SgAppearance.instance.apply();
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: Stack(
          textDirection: TextDirection.ltr,
          children: [
            Positioned.fill(child: _wrap(build(), lang, d.font, badge: badge)),
            // The keyboard area, drawn as a grey block so the image shows
            // where the keyboard starts.
            if (keyboard > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: keyboard,
                child: ColoredBox(color: Colors.grey.shade400),
              ),
          ],
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    if (after != null) {
      await after();
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(tester.takeException(), isNull, reason: '$screen ${d.name} $lang');
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 1.0);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      final f = File('$_dir/${d.name}/$screen-$lang.png');
      await f.parent.create(recursive: true);
      await f.writeAsBytes(bytes!.buffer.asUint8List());
    });
  }

  for (final lang in ['en', 'te']) {
    final te = lang == 'te';
    String tr(String en, String t) => te ? t : en;

    for (final d in _devices) {
      testWidgets('proof ${d.name} $lang', skip: _skipAll, (tester) async {
        SharedPreferences.setMockInitialValues({SgAppearance.localeKey: lang});
        await SgAppearance.instance.restore();

        final l = lookupAppLocalizations(Locale(lang));
        await shot(
          tester,
          d,
          'home',
          lang,
          () => d.tablet
              ? Stack(
                  children: [
                    const Positioned.fill(child: _tabletMap),
                    Positioned(
                      top: 52,
                      left: 16,
                      right: 16,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SgMapButton(
                            icon: SgIcons.menu,
                            label: l.menu,
                            onTap: () {},
                          ),
                          SgMapButton(
                            icon: SgIcons.user,
                            label: 'Account',
                            onTap: () {},
                          ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: SgReadableWidth(
                        child: HomeSheet(
                          search: SgSearchBar(
                            field: Text(
                              l.searchDestination,
                              style: SgText.body.copyWith(
                                color: SgColors.inkSubtle,
                              ),
                            ),
                          ),
                          chips: _chips(l, tr),
                          recents: _recents(tr),
                        ),
                      ),
                    ),
                  ],
                )
              : homeFrame(
                  searchText: l.searchDestination,
                  chips: _chips(l, tr),
                  recents: _recents(tr),
                ),
        );

        await shot(
          tester,
          d,
          'booking-sheet',
          lang,
          () => d.tablet
              ? SgMapSplit(
                  map: _tabletMap,
                  sheet: ChooseRideSheet(
                    options: RideOption.fromEstimates(
                      fourClasses(higher: true),
                    ),
                    selectedType: 'sedan',
                    onSelect: (_) {},
                    onConfirm: () {},
                    summary: l.minutesShort(24),
                    paymentLabel: l.payCash,
                    onChangePayment: () {},
                  ),
                )
              : chooseFrame(
                  options: RideOption.fromEstimates(fourClasses(higher: true)),
                  selected: 'sedan',
                  paymentLabel: l.payCash,
                  summary: l.minutesShort(24),
                ),
        );

        await shot(tester, d, 'trip', lang, () {
          final arriving = ArrivingT2Sheet(
            eta: l.arrivingInMin(3),
            headline: l.onTheWayTo(tr('Hitech City', 'హైటెక్ సిటీ')),
            meetLine: tr('Meet at Gate 2', 'గేట్ 2 వద్ద కలవండి'),
            status: l.statusOnTheWay,
            fareLine: '${l.payCash}',
            fareText: '₹248',
            lockedLabel: l.locked,
            driver: SgDriverRow(
              name: tr('Ravi Kumar', 'రవి కుమార్'),
              rating: '4.92',
              vehicleLine: tr('Maruti Dzire · White', 'మారుతి డిజైర్ · తెలుపు'),
              plate: 'TS 09 EX 4821',
            ),
            pinPanel: SgPinPanel(
              label: l.yourRideCode,
              hint: l.tellDriverInPerson,
              pin: '0000',
              showLabel: l.showCode,
              hideLabel: l.hideCode,
            ),
            actions: [
              SgIconButtonWide(icon: SgIcons.call, label: l.call, onTap: () {}),
              SgIconButtonWide(
                icon: SgIcons.message,
                label: l.message,
                onTap: () {},
              ),
              SgIconButtonWide(
                icon: SgIcons.share,
                label: l.share,
                onTap: () {},
              ),
            ],
            cancelLabel: l.cancelRide,
            onCancel: () {},
            cancelNote: l.freeToCancel,
          );
          return d.tablet
              ? SgMapSplit(map: _tabletMap, sheet: arriving)
              : tripFrame(
                  sheetHeight: 420,
                  sheet: SgScrollingSheet(child: arriving),
                );
        });

        await shot(
          tester,
          d,
          'receipt',
          lang,
          () => SafeArea(
            child: SgReadableWidth(
              child: ListView(
                padding: EdgeInsets.all(SgSpace.s4),
                children: [
                  TripCompleteView(
                    detailLine: tr(
                      'Inorbit Mall · 9:41 pm · 24 min',
                      'ఇన్‌ఆర్బిట్ మాల్ · 9:41 pm · 24 నిమి',
                    ),
                    paidLabel: paidLabelFor('upi', l: l),
                    fareText: '₹248',
                    paid: true,
                    below: const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        );
      });
    }
  }

  // Sign-in v2 (20 Dec): one number field with the prefix inside, globe
  // top-right, "Skip for now" under Continue, "New to SaaradhiGo? Create
  // account". 360x640 and 393x852; keyboard closed and open. Languages follow the market, so
  // Telugu is shown with +91, Spanish with +1 and English with both; each
  // language sheet lists only its market's languages.
  const signinSets = [
    ('en', [SignInCountry.india, SignInCountry.usa]),
    ('te', [SignInCountry.india]),
    ('es', [SignInCountry.usa]),
  ];
  for (final (lang, countries) in signinSets) {
    for (final d in _devices.where(
      (d) => d.name == '360x640' || d.name == '393x852',
    )) {
      testWidgets(
        'proof sign-in v2 ${d.name} $lang',
        skip: _dir == null || !_signinOnly,
        (tester) async {
          Future<void> prepare(SignInCountry country) async {
            SharedPreferences.setMockInitialValues({
              SgAppearance.localeKey: lang,
            });
            await SgAppearance.instance.restore(null, lang, country.isoCode);
          }

          for (final country in countries) {
            final tag = country == SignInCountry.india ? '91' : '1';
            for (final keyboard in [0.0, 300.0]) {
              await prepare(country);
              await shot(
                tester,
                d,
                'signin-plus$tag-${keyboard > 0 ? 'keyboard-open' : 'keyboard-closed'}',
                lang,
                () => LoginScreen(countryResolver: () async => country),
                keyboard: keyboard,
                after: keyboard > 0
                    ? () async {
                        await tester.tap(find.byType(TextField).first);
                        await tester.pump(const Duration(milliseconds: 400));
                      }
                    : null,
              );
            }
            // The globe's sheet: only this market's languages.
            await prepare(country);
            await shot(
              tester,
              d,
              'signin-language-sheet-plus$tag',
              lang,
              () => LoginScreen(countryResolver: () async => country),
              after: () async {
                await tester.tap(
                  find.byKey(const Key('login_language_button')),
                );
                await tester.pump(const Duration(milliseconds: 500));
              },
            );
          }
          final country = countries.first;
          final tag = country == SignInCountry.india ? '91' : '1';
          await prepare(country);
          await shot(
            tester,
            d,
            'signin-country-sheet',
            lang,
            () => LoginScreen(countryResolver: () async => country),
            after: () async {
              await tester.tap(find.byKey(const Key('login_country_prefix')));
              await tester.pump(const Duration(milliseconds: 500));
            },
          );
          // Create account: the same number, then the name step.
          await prepare(country);
          await shot(
            tester,
            d,
            'signup-plus$tag',
            lang,
            () => LoginScreen(
              countryResolver: () async => country,
              startInSignUp: true,
            ),
          );
          await prepare(country);
          await shot(
            tester,
            d,
            'signup-name',
            lang,
            () => SignUpDetailsScreen(
              phone: country.phoneFor('9000000000'),
              phoneProof: 'proof',
              deviceToken: () async => null,
            ),
          );
          // Opened by Book as a guest: why we ask, and "Skip for now". It keeps
          // the market the guest is browsing in.
          await prepare(country);
          final store = MarketConfigStore.instance;
          final before = store.current;
          if (country == SignInCountry.usa) store.debugSet(_usMarket);
          addTearDown(() => store.debugSet(before));
          await shot(
            tester,
            d,
            'signin-from-book',
            lang,
            () => LoginScreen(
              countryResolver: () async => country,
              returnReason: SignInReason.book,
            ),
          );
        },
      );
    }
  }

  testWidgets('proof QA badge on home 393x852 en', skip: _skipAll, (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({SgAppearance.localeKey: 'en'});
    await SgAppearance.instance.restore();
    await shot(
      tester,
      _devices[1],
      'home-qa-badge',
      'en',
      () => homeFrame(
        chips: _chips(lookupAppLocalizations(const Locale('en')), (a, b) => a),
        recents: _recents((a, b) => a),
      ),
      badge: true,
    );
  });
}
