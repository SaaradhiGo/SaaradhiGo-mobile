/// The size class: one object that says how big this window is, from BOTH its
/// width and its usable height, and every layout number that follows from it
/// (spacing, button and tile heights, logo size, content width, text step).
///
/// It is recomputed on every window change (rotation, split screen, a fold)
/// by `SgSizeScope`; screens read [SgLayout.current] in `build` (or
/// [SgLayout.of] when they want the dependency registered by the framework).
/// Nothing in a screen should spell a layout number of its own.
library;

import 'package:flutter/widgets.dart';

/// The width step. Tablet is by the shortest side (a tablet held either way).
enum SgWidthClass { compact, regular, large, tablet }

@immutable
class SgLayout {
  const SgLayout._(this.width, this.usableHeight, this.widthClass);

  /// A window of [size] with [insets] of status bar / navigation bar / cutout
  /// taken off its height. The keyboard is not an inset here: the class must
  /// not flip while the rider types.
  factory SgLayout.fromWindow(
    Size size, [
    EdgeInsets insets = EdgeInsets.zero,
  ]) {
    final usable = size.height - insets.top - insets.bottom;
    return SgLayout._(
      size.width,
      usable,
      classFor(size.width, size.shortestSide),
    );
  }

  factory SgLayout.fromMediaQuery(MediaQueryData m) =>
      SgLayout.fromWindow(m.size, m.viewPadding);

  /// Reads only the size and the system padding, so keyboard frames (view
  /// insets) do not rebuild the caller.
  factory SgLayout.fromContext(BuildContext context) => SgLayout.fromWindow(
    MediaQuery.sizeOf(context),
    MediaQuery.viewPaddingOf(context),
  );

  /// The width step: under 360 compact, 360-411 regular, 412-599 large (the
  /// mid-large phone), and a shortest side of 600 or more is a tablet.
  static SgWidthClass classFor(double width, double shortestSide) =>
      shortestSide >= 600
      ? SgWidthClass.tablet
      : width < 360
      ? SgWidthClass.compact
      : width >= 412
      ? SgWidthClass.large
      : SgWidthClass.regular;

  /// Registers a dependency on the window, so the caller rebuilds on change.
  static SgLayout of(BuildContext context) => SgLayout.fromContext(context);

  /// The layout of the window the app is in now; set by `SgSizeScope`.
  static SgLayout current = SgLayout.fromWindow(const Size(393, 852));

  final double width;

  /// Height minus the system insets (status bar, navigation bar, cutout).
  final double usableHeight;
  final SgWidthClass widthClass;

  static const shortHeight = 700.0;

  bool get tablet => widthClass == SgWidthClass.tablet;
  bool get compact => widthClass == SgWidthClass.compact;

  /// A short window: usable height under 700 dp.
  bool get short => usableHeight < shortHeight;

  /// The text step: compact 0.92 (display and heading only), regular 1.0,
  /// large phone 1.06, tablet 1.12. Nothing shrinks below 14.
  double get textScale => switch (widthClass) {
    SgWidthClass.compact => 0.92,
    SgWidthClass.regular => 1.0,
    SgWidthClass.large => 1.06,
    SgWidthClass.tablet => 1.12,
  };

  /// What the 4-48 spacing steps are multiplied by: a short phone tightens
  /// (0.75), a narrow one a little (0.875), a tablet in a tall window opens
  /// up (1.25).
  double get spaceFactor => tablet
      ? (short ? 1.0 : 1.25)
      : short
      ? 0.75
      : compact
      ? 0.875
      : 1.0;

  /// Minimum height of a button (it grows with its text).
  double get buttonHeight => tablet
      ? 60
      : short
      ? 48
      : compact
      ? 52
      : 56;

  /// Minimum height of a secondary (outlined) button.
  double get smallButtonHeight => short ? 44 : (tablet ? 52 : 48);

  /// Minimum height of a text field.
  double get fieldHeight => short ? 56 : 64;

  /// Minimum height of a list tile / language tile / option row.
  double get tileHeight => short ? 56 : (tablet ? 72 : 64);

  /// Minimum height of a chip (a filter or language choice).
  double get chipHeight => short ? 32 : (tablet ? 44 : 36);

  /// Minimum height of the small status pill on a trip sheet.
  double get pillHeight => short ? 20 : 22;

  /// Minimum height of a status badge (trip chip, "paid").
  double get statusBadgeHeight => short ? 24 : 28;

  /// Minimum height of a small tag.
  double get tagHeight => short ? 28 : 32;

  /// Minimum height of a row that looks like an input (the home pickup and
  /// destination fields, a header row).
  double get inputHeight => short ? 48 : (tablet ? 56 : 52);

  /// Minimum height of the bottom navigation bar.
  double get navHeight => short ? 56 : 64;

  /// Minimum touch target (the accessibility floor, never lower).
  double get touchHeight => 44;

  /// Minimum height of one code-entry box (a digit of the sign-in code).
  double get codeBoxHeight => short ? 52 : (tablet ? 64 : 60);

  /// The thin divider between a dial prefix and the number.
  double get dividerHeight => short ? 28 : 32;

  /// Minimum height of a card.
  double get cardHeight => short ? 72 : (tablet ? 104 : 88);

  /// The brand wordmark size in headers and on sign-in.
  double get wordmarkSize => short ? 32 : (tablet ? 48 : 40);

  /// A hero image or illustration box.
  double get heroSize => short ? 96 : (tablet ? 200 : 144);

  /// The widest a form or list screen gets: 560 on a tablet, unlimited on a
  /// phone.
  double get maxContentWidth => tablet ? 560 : double.infinity;

  @override
  bool operator ==(Object other) =>
      other is SgLayout &&
      other.widthClass == widthClass &&
      other.short == short;

  @override
  int get hashCode => Object.hash(widthClass, short);
}
