/// In-app banners: small, one line, gone in a few seconds, one at a time.
///
/// Round 7 (US tester round): banners were full SnackBars that stacked up and
/// sat on top of the booking sheet. A banner now replaces the one showing, is
/// one line with an ellipsis, and floats at the top of the screen, so it never
/// covers the bottom sheet.
library;

import 'package:flutter/material.dart';

import 'sg_tokens.dart';

/// How long a banner stays.
const kSgBannerDuration = Duration(seconds: 3);

/// A banner with an action ("Open settings") stays long enough to reach it.
const kSgBannerActionDuration = Duration(seconds: 8);

/// Space from the top edge to the banner's top (below the status bar).
const double kSgBannerTopGap = 8;

/// The bottom margin that parks a floating SnackBar at the top of a screen
/// that is [screenHeight] tall with [topInset] of status bar.
double sgBannerBottomMargin(double screenHeight, double topInset) {
  const bannerHeight = 48.0;
  final m = screenHeight - topInset - kSgBannerTopGap - bannerHeight;
  return m < 0 ? 0 : m;
}

/// Shows [text] as the one banner on screen, replacing any other.
void showSgBanner(
  BuildContext context,
  String text, {
  bool error = false,
  bool success = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final media = MediaQuery.of(context);
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        key: const Key('sg_banner'),
        duration: onAction == null
            ? kSgBannerDuration
            : kSgBannerActionDuration,
        action: (onAction == null || actionLabel == null)
            ? null
            : SnackBarAction(
                key: const Key('sg_banner_action'),
                label: actionLabel,
                onPressed: onAction,
              ),
        behavior: SnackBarBehavior.floating,
        dismissDirection: DismissDirection.up,
        backgroundColor: error
            ? SgColors.danger
            : (success ? SgColors.success : null),
        margin: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          sgBannerBottomMargin(media.size.height, media.padding.top),
        ),
        content: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: (error || success)
              ? TextStyle(color: SgColors.onDanger)
              : null,
        ),
      ),
    );
}
