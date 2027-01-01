import 'package:flutter/material.dart';
import '../../core/cancel_notice.dart';
import '../../l10n/current_strings.dart';

import '../../providers/unpaid_trips_provider.dart';
import '../../ui/sg_tokens.dart';
import '../../ui/sg_text.dart';
import '../../ui/sg_banner.dart';

/// Shown after a trip completes while its payment is still outstanding.
///
/// It sits above the app's navigator (MaterialApp.router builder), so it
/// cannot open a sheet or push a route from its own context. It used to try:
/// "Rate trip" called showModalBottomSheet with no Navigator above it, threw,
/// and did nothing (PRODUCT_AUDIT §2, Home). It now hands the tap to [onOpen],
/// which main.dart routes to the payment summary, where the rider pays and
/// then rates.
class PaymentPendingBanner extends StatelessWidget {
  const PaymentPendingBanner({
    super.key,
    required this.onOpen,
    this.message = 'Your last ride is waiting for payment',
    this.actionLabel = 'Pay now',
    this.icon = Icons.payment,
  });

  final IconData icon;

  /// Null while a payment is in progress.
  final VoidCallback? onOpen;

  /// An older unpaid trip says so and shows its amount ("Pay ₹343").
  final String message;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SgColors.gold500,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 8,
            bottom: 12,
            left: 16,
            right: 8,
          ),
          child: Row(
            children: [
              Icon(icon, color: SgColors.onGold),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: SgColors.onGold,
                    fontWeight: FontWeight.w600,
                    fontSize: SgText.sizeSmall,
                  ),
                ),
              ),
              TextButton(
                onPressed: onOpen,
                style: TextButton.styleFrom(
                  foregroundColor: SgColors.onGold,
                  minimumSize: const Size(48, 48),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pays an unpaid trip by checkout and says how it ended.
Future<void> payUnpaidTrip(
  BuildContext context,
  UnpaidTripsProvider unpaid,
  int tripId,
) async {
  final message = await unpaid.pay(tripId);
  if (message != null && context.mounted) {
    showSgBanner(context, message);
  }
}

/// "Your driver cancelled...", until the rider taps OK.
class CancelNoticeBanner extends StatelessWidget {
  const CancelNoticeBanner(this.notice, {super.key});

  final CancelNotice notice;

  @override
  Widget build(BuildContext context) => PaymentPendingBanner(
    key: const Key('cancel_notice'),
    icon: Icons.cancel_outlined,
    message: cancelNoticeText(sgStringsNow(), notice),
    actionLabel: sgStringsNow().dismiss,
    onOpen: CancelNoticeState.instance.clear,
  );
}
