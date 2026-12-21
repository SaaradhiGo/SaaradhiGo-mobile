/// The SaaradhiGo wordmark (brand v2): "Saaradhi" in ink plus "Go" in gold,
/// set in Inter Display Black (OFL, assets/fonts/OFL-Inter.txt).
///
/// * [SgBrandLockup]: the wordmark for headers and sign-in.
/// * [SgBrandWordmark]: the same, with an explicit ink colour and size.
library;

import 'package:flutter/material.dart';

import 'sg_text.dart';
import 'sg_tokens.dart';

/// "Go" in every theme.
const kBrandGold = Color(0xFFF5A623);

/// Ink for "Saaradhi" on light surfaces.
const kBrandInkLight = Color(0xFF111111);

/// "SaaradhiGo" text wordmark at [fontSize]. [ink] defaults to the theme's
/// brand ink (white on dark, #111111 on light).
class SgBrandWordmark extends StatelessWidget {
  const SgBrandWordmark({super.key, required this.fontSize, this.ink});
  final double fontSize;
  final Color? ink;

  @override
  Widget build(BuildContext context) {
    final dark = SgColors.isDark;
    final base = TextStyle(
      fontFamily: SgText.brand,
      fontSize: fontSize,
      height: 1.1,
      fontWeight: FontWeight.w900,
      letterSpacing: -fontSize * 0.02,
    );
    return Semantics(
      label: 'SaaradhiGo',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'Saaradhi',
              style: base.copyWith(
                color: ink ?? (dark ? Colors.white : kBrandInkLight),
              ),
            ),
            TextSpan(
              text: 'Go',
              style: base.copyWith(color: kBrandGold),
            ),
          ],
        ),
        maxLines: 1,
        softWrap: false,
      ),
    );
  }
}

/// Wordmark for headers. [wordmarkSize] is the header's nominal height (32-48);
/// the lettering is sized to it.
class SgBrandLockup extends StatelessWidget {
  const SgBrandLockup({super.key, this.wordmarkSize = 32});
  final double wordmarkSize;

  @override
  Widget build(BuildContext context) =>
      SgBrandWordmark(fontSize: wordmarkSize * 0.75);
}
