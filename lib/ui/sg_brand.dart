/// The SaaradhiGo mark (brand v1): one PNG, the launcher icon.
///
/// * [SgBrandBadge]: the mark alone.
/// * [SgBrandLockup]: app headers. Mark + "Saaradhi Go" in Cinzel 600.
library;

import 'package:flutter/material.dart';

import 'sg_text.dart';

const kBrandMarkAsset = 'assets/brand/app-icon.png';

/// The brand v1 mark: the launcher icon tile ("S." with the gold dot).
class SgBrandBadge extends StatelessWidget {
  const SgBrandBadge({super.key, this.size = 32});
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * 0.22),
    child: Image.asset(
      kBrandMarkAsset,
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'SaaradhiGo',
    ),
  );
}

/// Badge + "Saaradhi Go", for headers. Badge 32-48px.
class SgBrandLockup extends StatelessWidget {
  const SgBrandLockup({super.key, this.badgeSize = 32});
  final double badgeSize;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'SaaradhiGo',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SgBrandBadge(size: badgeSize),
        SizedBox(width: badgeSize / 4),
        Text('Saaradhi Go', style: SgText.brandLockup(badgeSize * 0.56)),
      ],
    ),
  );
}
