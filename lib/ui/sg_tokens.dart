/// Design-system tokens: Daylight (light) is the default palette; the
/// night-one black and gold is the optional dark theme (owner, 2026-11-06).
///
/// THIS IS THE ONLY FILE IN lib/ THAT MAY SPELL A COLOUR AS HEX.
/// `test/no_raw_colors_test.dart` fails on a `Color(0x...)` or a
/// `Colors.<name>` (other than `Colors.transparent`) anywhere else, and
/// `test/token_contrast_test.dart` checks every text pair here against WCAG.
///
/// [SgColors] reads the active [SgPalette]. The theme controller
/// (`sg_theme.dart`) swaps it and rebuilds the tree, so a widget must read
/// `SgColors.x` in `build`, never cache it in a `static const` or `initState`.
library;

import 'package:flutter/material.dart';

export 'sg_size_class.dart';
import 'sg_size_class.dart';

/// One complete set of colours. [dark] and [light] are the only instances.
@immutable
class SgPalette {
  const SgPalette._({
    required this.brightness,
    required this.bg000,
    required this.bg100,
    required this.bg200,
    required this.bg300,
    required this.line,
    required this.lineStrong,
    required this.ink,
    required this.inkMuted,
    required this.inkSubtle,
    required this.goldText,
    required this.goldLine,
    required this.goldSoft,
    required this.bgGlass,
    required this.pickup,
    required this.success,
    required this.danger,
    required this.onDanger,
    required this.shadow,
    required this.classBike,
    required this.classAuto,
    required this.classCar,
    required this.classComfort,
    required this.classSuv,
    required this.primary,
    required this.onPrimary,
    required this.logo,
    required this.route,
  });

  final Brightness brightness;

  /// Page.
  final Color bg000;

  /// Panel, sheet.
  final Color bg100;

  /// Row, card.
  final Color bg200;

  /// Input, pressed.
  final Color bg300;

  /// Divider.
  final Color line;

  /// Control edge (3:1 against the surfaces).
  final Color lineStrong;
  final Color ink;
  final Color inkMuted;
  final Color inkSubtle;

  /// Gold used as text, icons and selected edges (4.5:1 on every surface).
  final Color goldText;
  final Color goldLine;
  final Color goldSoft;
  final Color bgGlass;
  final Color pickup;
  final Color success;
  final Color danger;

  /// Text on a [danger] or [success] fill.
  final Color onDanger;

  /// Drop shadow under sheets and floating buttons. Never a glow.
  final Color shadow;
  final Color classBike;
  final Color classAuto;
  final Color classCar;
  final Color classComfort;
  final Color classSuv;

  /// The primary button's fill, the progress bars, the stars.
  final Color primary;

  /// Text and icons on [primary].
  final Color onPrimary;

  /// The brand logo.
  final Color logo;

  /// The trip's route line on the map.
  final Color route;

  static const dark = SgPalette._(
    brightness: Brightness.dark,
    bg000: Color(0xFF000000),
    bg100: Color(0xFF0F0F0F),
    bg200: Color(0xFF181818),
    bg300: Color(0xFF242424),
    line: Color(0xFF262626),
    lineStrong: Color(0xFF6E6A63),
    ink: Color(0xFFF3EEE6),
    inkMuted: Color(0xFFB4ADA2),
    inkSubtle: Color(0xFF948E84),
    goldText: Color(0xFFFFD700),
    goldLine: Color(0x38FFD700), // rgba(255,215,0,0.22)
    goldSoft: Color(0x1AFFD700), // rgba(255,215,0,0.10)
    bgGlass: Color(0xCC0F0F0F),
    pickup: Color(0xFF46C98B),
    success: Color(0xFF46C98B),
    danger: Color(0xFFFF6B5E),
    onDanger: Color(0xFF000000),
    shadow: Color(0x99000000),
    classBike: Color(0xFF8AB4FF),
    classAuto: Color(0xFF4FD1A5),
    classCar: Color(0xFFF2A65A),
    classComfort: Color(0xFFB9A3FF),
    classSuv: Color(0xFFAAB6C8),
    primary: Color(0xFFFFD700),
    onPrimary: Color(0xFF000000),
    logo: Color(0xFFFFD700),
    route: Color(0xFFFFD700),
  );

  // 17 Nov 2026: the product standard (white, light grey bands, three greys), as on the web.
  static const light = SgPalette._(
    brightness: Brightness.light,
    bg000: Color(0xFFFFFFFF),
    bg100: Color(0xFFFFFFFF),
    bg200: Color(0xFFF6F6F6),
    bg300: Color(0xFFE4E4E4),
    line: Color(0xFFE4E4E4),
    lineStrong: Color(0xFF8A8A8A),
    ink: Color(0xFF121212),
    inkMuted: Color(0xFF4A4A4A),
    inkSubtle: Color(0xFF6B6B6B),
    goldText: Color(0xFF8A5A00), // gold as text, and links
    goldLine: Color(0x478A5300), // rgba(138,83,0,0.28)
    goldSoft: Color(
      0xFFF6F6F6,
    ), // 18 Nov: selected fills are the grey band, not cream
    bgGlass: Color(0xCCFFFFFF),
    pickup: Color(0xFF0D7762), // spec #0E7C66 is 4.44:1 on bg-200; matches web
    success: Color(0xFF0B6B57),
    danger: Color(0xFFB3261E),
    onDanger: Color(0xFFFFFFFF),
    shadow: Color(0x29000000),
    classBike: Color(0xFF1D4ED8),
    classAuto: Color(0xFF0B6B57),
    classCar: Color(0xFF8A5300),
    classComfort: Color(0xFF5B3FA8),
    classSuv: Color(0xFF334155),
    primary: Color(0xFFF5A623), // marigold
    onPrimary: Color(0xFF121212),
    logo: Color(0xFF7A6000), // the deep-gold flat logo
    route: Color(0xFF121212),
  );
}

/// The colours a widget paints with, from the active palette.
class SgColors {
  SgColors._();

  /// The palette in use. Only the theme controller sets it.
  static SgPalette palette = SgPalette.light;
  static SgPalette get _active => palette;

  static bool get isDark => _active.brightness == Brightness.dark;

  static Color get bg000 => _active.bg000;
  static Color get bg100 => _active.bg100;
  static Color get bg200 => _active.bg200;
  static Color get bg300 => _active.bg300;
  static Color get line => _active.line;
  static Color get lineStrong => _active.lineStrong;
  static Color get ink => _active.ink;
  static Color get inkMuted => _active.inkMuted;
  static Color get inkSubtle => _active.inkSubtle;

  /// Fill: the primary button, progress, the stars. Gold #FFD700 on dark,
  /// marigold #F5A623 on light.
  static Color get gold500 => _active.primary;
  static const gold300 = Color(0xFFFFE34D);
  static const gold700 = Color(0xFFD4B200);

  /// Text on [gold500]: black on dark, ink on light.
  static Color get onGold => _active.onPrimary;

  /// Gold that never changes with the theme: Saaradhi Black screens and
  /// badges and the PIN panel are black and gold in both themes.
  static const brandGold = Color(0xFFFFD700);

  /// SaaradhiGo wordmark (brand v2): "Go", ink on light, white on dark.
  static const wordmarkGold = Color(0xFFF5A623);
  static const wordmarkInk = Color(0xFF111111);
  static const wordmarkOnDark = Color(0xFFFFFFFF);

  /// The brand logo (#7A6000 on light).
  static Color get logo => _active.logo;

  /// The trip's route line: ink on light, gold on dark.
  static Color get route => _active.route;

  /// The route's width in logical pixels (5 on light).
  static double get routeWidth => isDark ? 4.5 : 5;
  static Color get goldText => _active.goldText;
  static Color get goldSoft => _active.goldSoft;
  static Color get goldLine => _active.goldLine;

  /// Print only, never UI.
  static const logoClassic = Color(0xFFD6A83E);
  static Color get bgGlass => _active.bgGlass;

  // The dark basemap (the light one is assets/maps/sg_map_light.json).
  static const mapGround = Color(0xFF0A0A0A);
  static const mapStreet = Color(0xFF18181B);
  static const mapArterial = Color(0xFF27272A);
  static const mapHighway = Color(0xFF3A3205);
  static const mapWater = Color(0xFF0A1418);
  static const mapPark = Color(0xFF0D140E);
  static const mapLabel = Color(0xFF7D8BA1);

  /// Land in the Daylight basemap (the placeholder's plain surface on light).
  static const mapLandLight = Color(0xFFEFEAE1);

  /// The blue IND strip on an Indian number plate.
  static const plateBlue = Color(0xFF003399);

  /// The number plate and the premium class.
  static const champagne = Color(0xFFFFF4BF);
  static Color get pickup => _active.pickup;
  static Color get success => _active.success;
  static Color get danger => _active.danger;
  static Color get onDanger => _active.onDanger;
  static Color get shadow => _active.shadow;

  // Signed-in designs (2026-11-08): soft fills behind status pills and the
  // ride code, and the hairline between rows. Light values are the design's.
  static Color get okSoft =>
      isDark ? const Color(0xFF12342B) : const Color(0xFFDDF1E6);
  static Color get warnSoft =>
      isDark ? const Color(0xFF3A2E14) : const Color(0xFFFCEFD3);
  static Color get codeSoft =>
      isDark ? const Color(0xFF2A2416) : const Color(0xFFF6EBD3);
  static Color get divider => isDark ? _active.line : const Color(0xFFF0EBE2);

  /// Pure black and white, for the few things that are black or white in both
  /// themes (a photo scrim, the white ring on a marker).
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);

  /// Behind photos and modal barriers, both themes.
  static const scrim = Color(0x99000000);

  /// Icon colour for a vehicle class.
  static Color vehicleClass(SgVehicleClass c) => switch (c) {
    SgVehicleClass.bike => _active.classBike,
    SgVehicleClass.auto => _active.classAuto,
    SgVehicleClass.car => _active.classCar,
    SgVehicleClass.comfort => _active.classComfort,
    SgVehicleClass.suv => _active.classSuv,
    SgVehicleClass.premium => champagne,
  };

  /// The tile behind a vehicle class icon: 14% of its colour over bg-100
  /// (premium: champagne on black, both themes).
  static Color vehicleClassTile(SgVehicleClass c) => c == SgVehicleClass.premium
      ? Color.alphaBlend(champagne.withValues(alpha: 0.14), black)
      : Color.alphaBlend(vehicleClass(c).withValues(alpha: 0.14), bg100);
}

/// `#rrggbb` for an API that takes a colour as a string (the map style, the
/// payment sheets). Alpha is dropped.
String sgHex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// The six colour classes a vehicle type can show as.
enum SgVehicleClass { bike, auto, car, comfort, suv, premium }

class SgRadius {
  SgRadius._();
  static const sm = 8.0;

  /// Buttons, inputs, rows.
  static const md = 16.0;

  /// Cards, sheets.
  static const lg = 22.0;
  static const xl = 32.0;
  static const pill = 999.0;
}

/// The spacing steps. They follow the size class ([SgLayout.spaceFactor]): a
/// short phone tightens, a tablet opens up. Read them in `build`; they are
/// not constants.
class SgSpace {
  SgSpace._();
  static double _f(double v) =>
      (v * SgLayout.current.spaceFactor * 2).round() / 2;
  static double get s1 => _f(4);
  static double get s2 => _f(8);
  static double get s3 => _f(12);
  static double get s4 => _f(16);
  static double get s5 => _f(24);
  static double get s6 => _f(32);
  static double get s7 => _f(48);
}

/// Minimum touch target on mobile.
const double kSgTouch = 48;

/// Motion: press feedback and sheets, ease-out (spec 1.0).
class SgMotion {
  SgMotion._();
  static const press = Duration(milliseconds: 140);
  static const sheet = Duration(milliseconds: 240);
  static const curve = Curves.easeOut;
}

/// The product standard (owner brief, 17 Nov 2026), the same values as the web's `--ui-*` tokens:
/// white ground, very light grey bands, three text greys, black header, gold only for the primary
/// action and key highlights, status colours only for status. Light unless the person chooses dark.
/// `sg_standard_theme.dart` builds the app theme from it; Phase 2 moves every screen onto it.
@immutable
class SgStandardPalette {
  const SgStandardPalette._({
    required this.brightness,
    required this.bg,
    required this.band,
    required this.surface,
    required this.line,
    required this.lineStrong,
    required this.text,
    required this.text2,
    required this.text3,
    required this.ink,
    required this.onInk,
    required this.gold,
    required this.onGold,
    required this.goldText,
    required this.ok,
    required this.okBg,
    required this.warn,
    required this.warnBg,
    required this.bad,
    required this.badBg,
  });

  final Brightness brightness;
  final Color bg,
      band,
      surface,
      line,
      lineStrong,
      text,
      text2,
      text3,
      ink,
      onInk;
  final Color gold, onGold, goldText, ok, okBg, warn, warnBg, bad, badBg;

  static const light = SgStandardPalette._(
    brightness: Brightness.light,
    bg: Color(0xFFFFFFFF),
    band: Color(0xFFF6F6F6),
    surface: Color(0xFFFFFFFF),
    line: Color(0xFFE4E4E4),
    lineStrong: Color(0xFFBDBDBD),
    text: Color(0xFF121212),
    text2: Color(0xFF4A4A4A),
    text3: Color(0xFF6B6B6B),
    ink: Color(0xFF000000),
    onInk: Color(0xFFFFFFFF),
    gold: Color(0xFFF5A623),
    onGold: Color(0xFF121212),
    goldText: Color(0xFF8A5A00),
    ok: Color(0xFF0D7762),
    okBg: Color(0xFFE8F3F0),
    warn: Color(0xFF8A5A00),
    warnBg: Color(0xFFFFF4DC),
    bad: Color(0xFFB3261E),
    badBg: Color(0xFFFCECEB),
  );

  static const dark = SgStandardPalette._(
    brightness: Brightness.dark,
    bg: Color(0xFF0B0B0B),
    band: Color(0xFF141414),
    surface: Color(0xFF161616),
    line: Color(0xFF2C2C2C),
    lineStrong: Color(0xFF4A4A4A),
    text: Color(0xFFF2F2F2),
    text2: Color(0xFFC4C4C4),
    text3: Color(0xFF9A9A9A),
    ink: Color(0xFF000000),
    onInk: Color(0xFFFFFFFF),
    gold: Color(0xFFF5A623),
    onGold: Color(0xFF121212),
    goldText: Color(0xFFF5C451),
    ok: Color(0xFF3CC29E),
    okBg: Color(0xFF0F2A23),
    warn: Color(0xFFF5C451),
    warnBg: Color(0xFF2B2210),
    bad: Color(0xFFF2867E),
    badBg: Color(0xFF2E1412),
  );
}

/// The standard's sizes: type 14/16/20/28/40, an 8 px grid, 48 px buttons, one radius.
abstract final class SgStandard {
  static const small = 14.0,
      body = 16.0,
      title = 20.0,
      heading = 28.0,
      display = 40.0;
  static const space1 = 8.0,
      space2 = 16.0,
      space3 = 24.0,
      space4 = 32.0,
      space6 = 48.0;
  static const buttonHeight = 48.0, tapTarget = 44.0;
  static const radius = 12.0, cardRadius = 16.0;
  static const icon = 24.0, iconSmall = 20.0, iconStroke = 1.75;
}
