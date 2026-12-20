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
import 'package:saaradhigo_rider/core/market/sign_in_country.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/providers/auth_provider.dart';
import 'package:saaradhigo_rider/screens/components/misconfigured_build_screen.dart';
import 'package:saaradhigo_rider/screens/auth/login_screen.dart';
import 'package:saaradhigo_rider/ui/choose_ride_sheet.dart';
import 'package:saaradhigo_rider/ui/home_sheet.dart';
import 'package:saaradhigo_rider/ui/sg_appearance.dart';
import 'package:saaradhigo_rider/ui/sg_layout.dart';
import 'package:saaradhigo_rider/ui/sg_text.dart';
import 'package:saaradhigo_rider/ui/sg_tokens.dart';
import 'package:saaradhigo_rider/ui/sg_widgets.dart';
import 'package:saaradhigo_rider/ui/trip_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/rider_ui_fixtures.dart';

final String? _dir = Platform.environment['PROOF_DIR'];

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

List<SavedChipData> _chips(String Function(String, String) tr) => [
  SavedChipData(label: tr('Home', 'ఇల్లు'), icon: SgIcons.home, onTap: () {}),
  SavedChipData(label: tr('Work', 'ఆఫీస్'), icon: SgIcons.work, onTap: () {}),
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
        home: child is LoginScreen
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
        child: _wrap(build(), lang, d.font, badge: badge),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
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
      testWidgets('proof ${d.name} $lang', skip: _dir == null, (tester) async {
        Future<void> login(String name, {required bool first}) async {
          SharedPreferences.setMockInitialValues(
            first ? {} : {SgAppearance.localeKey: lang},
          );
          await SgAppearance.instance.restore();
          await shot(
            tester,
            d,
            name,
            lang,
            () => LoginScreen(countryResolver: () async => SignInCountry.india),
            after: first && te
                ? () async {
                    await SgAppearance.instance.setLanguage('te');
                    await tester.pump(const Duration(milliseconds: 400));
                  }
                : null,
          );
        }

        await login('signin-first-launch', first: true);
        await login('signin-returning', first: false);
        if (d.name == '393x852' || d.name == '360x640') {
          SharedPreferences.setMockInitialValues({
            SgAppearance.localeKey: lang,
          });
          await SgAppearance.instance.restore();
          await shot(
            tester,
            d,
            'signin-keyboard-open',
            lang,
            () => LoginScreen(countryResolver: () async => SignInCountry.india),
            keyboard: 300,
          );
        }
        SharedPreferences.setMockInitialValues({SgAppearance.localeKey: lang});
        await SgAppearance.instance.restore();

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
                            label: 'Menu',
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
                              tr('Search destination', 'గమ్యం వెతకండి'),
                              style: SgText.body.copyWith(
                                color: SgColors.inkSubtle,
                              ),
                            ),
                          ),
                          chips: _chips(tr),
                          recents: _recents(tr),
                        ),
                      ),
                    ),
                  ],
                )
              : homeFrame(
                  chips: [
                    SavedChipData(
                      label: tr('Home', 'ఇల్లు'),
                      icon: SgIcons.home,
                      onTap: () {},
                    ),
                    SavedChipData(
                      label: tr('Work', 'ఆఫీస్'),
                      icon: SgIcons.work,
                      onTap: () {},
                    ),
                    SavedChipData(
                      label: tr('RGIA Airport', 'విమానాశ్రయం'),
                      onTap: () {},
                    ),
                  ],
                  recents: [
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
                  ],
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
                    summary: tr('12.4 km · 24 min', '12.4 కి.మీ · 24 నిమి'),
                    paymentLabel: tr('Cash', 'నగదు'),
                    onChangePayment: () {},
                  ),
                )
              : chooseFrame(
                  options: RideOption.fromEstimates(fourClasses(higher: true)),
                  selected: 'sedan',
                ),
        );

        await shot(tester, d, 'trip', lang, () {
          final arriving = ArrivingSheet(
            headline: tr('Ravi is 3 min away', 'రవి 3 నిమిషాల్లో వస్తున్నారు'),
            badge: tr('On the way', 'దారిలో ఉన్నారు'),
            meetLine: tr('Meet at Gate 2', 'గేట్ 2 వద్ద కలవండి'),
            driver: DriverCardData(
              name: tr('Ravi Kumar', 'రవి కుమార్'),
              rating: '4.92',
              vehicleLine: tr('Maruti Dzire · White', 'మారుతి డిజైర్ · తెలుపు'),
              plate: 'TS 09 EX 4821',
            ),
            pin: '0000',
            onCancel: () {},
            actions: [
              SgActionData(
                key: 'c',
                label: tr('Call', 'కాల్'),
                icon: SgIcons.call,
                onTap: () {},
              ),
              SgActionData(
                key: 'm',
                label: tr('Message', 'సందేశం'),
                icon: SgIcons.message,
                onTap: () {},
              ),
              SgActionData(
                key: 's',
                label: tr('Share trip', 'ట్రిప్ షేర్'),
                icon: SgIcons.share,
                onTap: () {},
              ),
              SgActionData(
                key: 'x',
                label: tr('Safety', 'భద్రత'),
                icon: SgIcons.shield,
                danger: true,
                onTap: () {},
              ),
            ],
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
                    paidLabel: paidLabelFor('upi'),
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

  testWidgets('proof QA badge on home 393x852 en', skip: _dir == null, (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({SgAppearance.localeKey: 'en'});
    await SgAppearance.instance.restore();
    await shot(
      tester,
      _devices[1],
      'home-qa-badge',
      'en',
      () =>
          homeFrame(chips: _chips((a, b) => a), recents: _recents((a, b) => a)),
      badge: true,
    );
  });
}
