/// In-app banners: small, one line, gone in a few seconds, one at a time.
///
/// Round 7 (US tester round): banners were full SnackBars that stacked up and
/// sat on top of the booking sheet. A banner now replaces the one showing and
/// floats at the top of the screen, so it never covers the bottom sheet.
/// Round 19: the whole message is shown on as many lines as it needs (it was
/// cut after one line: "Too many tries. Try again in an ...").
library;

import 'package:flutter/material.dart';

import 'sg_tokens.dart';

/// How long a banner stays.
const kSgBannerDuration = Duration(seconds: 3);

/// A banner with an action ("Open settings") stays long enough to reach it.
const kSgBannerActionDuration = Duration(seconds: 8);

/// Space from the top edge to the banner's top (below the status bar).
const double kSgBannerTopGap = 8;

/// Height of a banner with an action, at least (the action sits beside the
/// text). Round 16: an action banner was laid out for one line, the action
/// wrapped under the text, and the taller banner grew up under the status bar.
const double kSgBannerActionHeight = 72;

/// How tall the banner holding [text] is, so it can be parked at the top and
/// grow downwards rather than under the status bar.
double sgBannerHeight(
  BuildContext context,
  String text, {
  String? actionLabel,
}) {
  final media = MediaQuery.of(context);
  final theme = Theme.of(context);
  final style =
      theme.snackBarTheme.contentTextStyle ??
      theme.textTheme.bodyMedium ??
      const TextStyle();
  TextPainter paint(String s, double width) => TextPainter(
    text: TextSpan(text: s, style: style),
    textDirection: Directionality.of(context),
    textScaler: media.textScaler,
  )..layout(maxWidth: width);
  var width = media.size.width - 2 * 16 - 2 * 16;
  if (actionLabel != null) {
    width -= paint(actionLabel, media.size.width / 2).width + 40;
  }
  final painter = paint(text, width < 80 ? 80 : width);
  final height = painter.height + 28;
  painter.dispose();
  final floor = actionLabel == null ? 48.0 : kSgBannerActionHeight;
  return height < floor ? floor : height;
}

/// The bottom margin that parks a floating SnackBar at the top of a screen
/// that is [screenHeight] tall with [topInset] of status bar.
///
/// The Scaffold lifts a floating SnackBar above the system navigation bar
/// ([bottomInset]), so that much less margin is needed. Round 16: on a phone
/// with the 3-button bar (48 dp) the banner rose under the status bar.
double sgBannerBottomMargin(
  double screenHeight,
  double topInset, {
  double bannerHeight = 48,
  double bottomInset = 0,
}) {
  final m =
      screenHeight - topInset - bottomInset - kSgBannerTopGap - bannerHeight;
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
  final action = (onAction == null || actionLabel == null)
      ? null
      : SnackBarAction(
          key: const Key('sg_banner_action'),
          label: actionLabel,
          onPressed: onAction,
        );
  final withAction = action != null;
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        key: const Key('sg_banner'),
        duration: onAction == null
            ? kSgBannerDuration
            : kSgBannerActionDuration,
        action: action,
        // A SnackBar with an action stays until tapped unless told otherwise;
        // it then covers the next screen's title and back button.
        persist: false,
        // Keep the action beside the text, never wrapped under it.
        actionOverflowThreshold: 1,
        behavior: SnackBarBehavior.floating,
        dismissDirection: DismissDirection.up,
        backgroundColor: error
            ? SgColors.danger
            : (success ? SgColors.success : null),
        margin: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          sgBannerBottomMargin(
            media.size.height,
            media.padding.top,
            bannerHeight: sgBannerHeight(
              context,
              text,
              actionLabel: withAction ? actionLabel : null,
            ),
            bottomInset: media.viewPadding.bottom,
          ),
        ),
        content: Text(
          text,
          style: (error || success)
              ? TextStyle(color: SgColors.onDanger)
              : null,
        ),
      ),
    );
}
