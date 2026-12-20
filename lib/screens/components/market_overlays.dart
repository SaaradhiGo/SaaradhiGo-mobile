import '../../ui/appearance_settings.dart' show sgStrings;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/map_provider.dart';
import '../../providers/unpaid_trips_provider.dart';
import '../../services/launch_interest_service.dart';
import '../../services/online_payment.dart';
import '../../services/unpaid_trip_service.dart';

import '../../core/market/app_http_client.dart';
import '../../core/market/booking_refusal.dart';
import '../../core/market/market_config.dart';
import '../../core/market/market_config_store.dart';

import '../../ui/sg_tokens.dart';
import '../../ui/sg_text.dart';
import '../../l10n/current_strings.dart';

Color get _gold => SgColors.goldText;
Color get _goldFill => SgColors.gold500;
Color get _ink => SgColors.onGold;

/// Blocking screen for 426 APP_UPDATE_REQUIRED. Shown instead of the app;
/// the only way forward is the store link from the response body.
class UpdateRequiredScreen extends StatelessWidget {
  const UpdateRequiredScreen({super.key, required this.info, this.onOpenStore});

  final UpdateRequired info;
  final Future<void> Function(String url)? onOpenStore;

  @override
  Widget build(BuildContext context) {
    final url = info.storeUrl;
    return Material(
      color: SgColors.bg200,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.system_update, color: _gold, size: 56),
                const SizedBox(height: 24),
                Text(
                  sgStringsNow().ltUpdateRequired,
                  key: Key('update_required_title'),
                  style: TextStyle(
                    color: SgColors.ink,
                    fontSize: SgText.sizeHeading,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  info.message ?? sgStringsNow().msgUpdateApp,
                  key: const Key('update_required_message'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: SgColors.inkMuted,
                    fontSize: SgText.sizeBody,
                  ),
                ),
                if (url != null) ...[
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      key: const Key('update_required_button'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _goldFill,
                        foregroundColor: _ink,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: () async {
                        if (onOpenStore != null) {
                          await onOpenStore!(url);
                        } else {
                          await launchUrl(
                            Uri.parse(url),
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
                      child: Text(sgStrings(context).update),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Active maintenance / info notices from app-config. Dismissible unless the
/// notice says it blocks. No notices => renders nothing.
class NoticeBanner extends StatefulWidget {
  const NoticeBanner({super.key, required this.notices});

  final List<AppNotice> notices;

  @override
  State<NoticeBanner> createState() => _NoticeBannerState();

  @visibleForTesting
  static void resetDismissed() => _NoticeBannerState._dismissed.clear();
}

class _NoticeBannerState extends State<NoticeBanner> {
  // Dismissed for this app session; a notice comes back on the next launch.
  static final Set<int> _dismissed = <int>{};

  @override
  Widget build(BuildContext context) {
    final visible = widget.notices
        .where((n) => n.blocking || !_dismissed.contains(n.id))
        .toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final n in visible)
          Material(
            key: Key('notice_${n.id}'),
            color: n.severity == 'warning' ? SgColors.gold500 : SgColors.bg300,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.of(context).padding.top + 8,
                8,
                8,
              ),
              child: Row(
                children: [
                  Icon(
                    n.severity == 'warning'
                        ? Icons.warning_amber_rounded
                        : Icons.info_outline,
                    color: n.severity == 'warning'
                        ? SgColors.onGold
                        : SgColors.ink,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      n.message,
                      style: TextStyle(
                        color: n.severity == 'warning'
                            ? SgColors.onGold
                            : SgColors.ink,
                        fontSize: SgText.sizeSmall,
                      ),
                    ),
                  ),
                  if (!n.blocking)
                    IconButton(
                      key: Key('notice_dismiss_${n.id}'),
                      icon: Icon(
                        Icons.close,
                        color: n.severity == 'warning'
                            ? SgColors.onGold
                            : SgColors.ink,
                        size: 18,
                      ),
                      onPressed: () => setState(() => _dismissed.add(n.id)),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The card shown when a booking is refused with CITY_PAUSED / CITY_NOT_LIVE.
class BookingRefusalCard extends StatelessWidget {
  const BookingRefusalCard({
    super.key,
    required this.refusal,
    this.onDismiss,
    this.onNotifyMe,
    this.onPay,
    this.onPayTrip,
    this.onPayNewCard,
    this.onRebook,
  });

  final BookingRefusal refusal;

  /// "Pay now" on a US card trip: defaults to [UnpaidTripService.pay].
  final Future<UnpaidPayResult> Function()? onPay;

  /// "Pay ₹X now" in India: checkout for the trip, as from "Your rides"
  /// ([UnpaidTripsProvider.payByCheckout]).
  final Future<OnlinePaymentResult> Function(int tripId)? onPayTrip;

  /// US "Use another card": Stripe's sheet for the trip
  /// ([UnpaidTripsProvider.payByNewCard]).
  final Future<OnlinePaymentResult> Function(int tripId)? onPayNewCard;

  /// "Book now" once paid: sends the refused ride again.
  final Future<void> Function()? onRebook;

  final VoidCallback? onDismiss;

  /// "Tell me when we launch": registers the pickup with the server and says
  /// whether it was taken. Defaults to [LaunchInterestService].
  final Future<bool> Function(LatLng pickup)? onNotifyMe;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        key: const Key('booking_refusal_card'),
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        decoration: BoxDecoration(
          color: SgColors.bg300,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _gold.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: _gold),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    refusal.message,
                    key: const Key('booking_refusal_message'),
                    style: TextStyle(
                      color: SgColors.ink,
                      fontSize: SgText.sizeSmall,
                    ),
                  ),
                  if (refusal.totalLine != null)
                    Text(
                      refusal.totalLine!,
                      key: const Key('unpaid_total'),
                      style: TextStyle(
                        color: SgColors.ink,
                        fontSize: SgText.sizeSmall,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (refusal.canPayByCheckout)
                    _PayNowButton(
                      dues: [
                        for (final d in refusal.payDues)
                          if (d.tripId != null) d,
                      ],
                      payOne: (d) => payTripForBooking(
                        d.tripId!,
                        onPayTrip ?? UnpaidTripsProvider.payByCheckout,
                      ),
                      onRebook: onRebook,
                      onDismiss: onDismiss,
                    )
                  else if (refusal.canPay)
                    _PayNowButton(
                      dues: refusal.payDues,
                      payOne: (d) => onPay != null
                          ? onPay!()
                          : UnpaidTripService().pay(tripId: d.tripId),
                      onRebook: onRebook,
                      onDismiss: onDismiss,
                    ),
                  if (refusal.newCardNeeded)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        sgStrings(context).savedCardCantBeUsed,
                        key: const Key('unpaid_new_card_needed'),
                        style: TextStyle(
                          color: SgColors.ink,
                          fontSize: SgText.sizeSmall,
                        ),
                      ),
                    ),
                  if (refusal.canPayNewCard)
                    _PayNowButton(
                      dues: [
                        for (final d in refusal.payDues)
                          if (d.tripId != null) d,
                      ],
                      payOne: (d) => payTripForBooking(
                        d.tripId!,
                        onPayNewCard ?? UnpaidTripsProvider.payByNewCard,
                      ),
                      label: (_) => sgStrings(context).useAnotherCard,
                      buttonKey: const Key('unpaid_new_card_button'),
                      onRebook: onRebook,
                      onDismiss: onDismiss,
                    ),
                  if (refusal.canAskToBeTold)
                    _NotifyMeButton(
                      pickup: refusal.pickup!,
                      onNotifyMe:
                          onNotifyMe ?? LaunchInterestService().register,
                    ),
                ],
              ),
            ),
            TextButton(
              key: const Key('booking_refusal_ok'),
              onPressed: onDismiss,
              child: Text(
                sgStrings(context).okButton,
                style: TextStyle(color: _gold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotifyMeButton extends StatefulWidget {
  const _NotifyMeButton({required this.pickup, required this.onNotifyMe});

  final LatLng pickup;
  final Future<bool> Function(LatLng pickup) onNotifyMe;

  @override
  State<_NotifyMeButton> createState() => _NotifyMeButtonState();
}

class _NotifyMeButtonState extends State<_NotifyMeButton> {
  bool _busy = false;
  bool? _done;

  Future<void> _tap() async {
    setState(() => _busy = true);
    final ok = await widget.onNotifyMe(widget.pickup);
    if (mounted) {
      setState(() {
        _busy = false;
        _done = ok;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_done == true) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          sgStringsNow().ltLaunchThanks,
          key: const Key('launch_interest_done'),
          style: TextStyle(color: SgColors.success, fontSize: SgText.sizeSmall),
        ),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        key: const Key('launch_interest_button'),
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        onPressed: _busy ? null : _tap,
        child: Text(
          _done == false
              ? "Couldn't save that. Try again"
              : 'Tell me when we launch',
          style: TextStyle(color: _gold, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Wraps the routed app: blocking update screen, notices at the top, booking
/// refusal at the bottom. Sits in MaterialApp.router(builder: ...).
class MarketOverlays extends StatelessWidget {
  const MarketOverlays({
    super.key,
    required this.child,
    this.update,
    this.refusals,
    this.market,
    this.onRebook,
  });

  final Widget child;
  final UpdateRequiredState? update;
  final BookingRefusalState? refusals;
  final MarketConfigStore? market;

  /// "Book now" after paying the trip that refused the booking.
  final Future<void> Function()? onRebook;

  @override
  Widget build(BuildContext context) {
    final u = update ?? UpdateRequiredState.instance;
    final r = refusals ?? BookingRefusalState.instance;
    final m = market ?? MarketConfigStore.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([u, r, m]),
      builder: (context, _) {
        final info = u.info;
        if (info != null) return UpdateRequiredScreen(info: info);
        final refusal = r.latest;
        return Stack(
          children: [
            child,
            if (m.current.notices.isNotEmpty)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: NoticeBanner(notices: m.current.notices),
              ),
            if (refusal != null)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: BookingRefusalCard(
                    refusal: refusal,
                    onDismiss: r.dismiss,
                    onRebook: onRebook,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The market config for [context], rebuilding when it changes. Tolerates a
/// tree with no [MarketConfigStore] provider (older tests, previews) by
/// falling back to the app-wide instance.
///
/// Pass `listen: false` from an event handler. Listening outside `build`
/// fails a Provider assertion in debug builds: on the login screen that threw
/// on "Continue", so a debug (QA) build could not sign in at all.
MarketConfig marketOf(BuildContext context, {bool listen = true}) {
  try {
    return Provider.of<MarketConfigStore>(context, listen: listen).current;
  } on ProviderNotFoundException {
    return MarketConfigStore.instance.current;
  }
}

/// Pays the unpaid trip that refused a booking by checkout. Paid, or nothing
/// owed after all (a promo, a trip already paid), means the rider may book.
Future<UnpaidPayResult> payTripForBooking(
  int tripId,
  Future<OnlinePaymentResult> Function(int tripId) pay,
) async {
  try {
    final r = await pay(tripId);
    final ok =
        r.outcome == OnlinePaymentOutcome.paid ||
        r.outcome == OnlinePaymentOutcome.notCharged;
    return UnpaidPayResult(
      paid: ok,
      message: ok ? kUnpaidPaidMessage : unpaidPayMessage(r),
    );
  } catch (e) {
    debugPrint('Unpaid trip pay at booking failed: $e');
    return UnpaidPayResult(
      paid: false,
      message: kPaymentUnavailableMessage,
    );
  }
}

/// After paying, the same ride is sent again: the same quote, so the fare
/// stays locked while the quote is valid; an expired quote comes back as
/// QUOTE_EXPIRED with the new fare to confirm. A US card booking holds the
/// card again first. Returns what to tell the rider, or null.
Future<String?> rebookAfterPaying(
  MapProvider mp,
  void Function(String location) push,
) async {
  if (!mp.canRebook) return sgStringsNow().msgPaidChooseAgain;
  final problem = await mp.holdCardIfNeeded();
  if (problem != null) return problem.isEmpty ? null : problem;
  push('/searching-driver');
  return null;
}

/// Pays the unpaid trips one after another ("Pay ₹343 now", then the next
/// one's amount); "Book now" only once every one is paid.
class _PayNowButton extends StatefulWidget {
  const _PayNowButton({
    required this.dues,
    required this.payOne,
    this.onRebook,
    this.onDismiss,
    this.label,
    this.buttonKey,
  });

  final List<UnpaidDue> dues;
  final Future<UnpaidPayResult> Function(UnpaidDue due) payOne;

  /// The button's words for a due; its own "Pay ₹343 now" by default.
  final String Function(UnpaidDue due)? label;
  final Key? buttonKey;
  final Future<void> Function()? onRebook;
  final VoidCallback? onDismiss;

  @override
  State<_PayNowButton> createState() => _PayNowButtonState();
}

class _PayNowButtonState extends State<_PayNowButton> {
  bool _busy = false;
  int _paid = 0;
  UnpaidPayResult? _result;

  bool get _allPaid => _paid >= widget.dues.length;

  Future<void> _tap() async {
    setState(() => _busy = true);
    final r = await widget.payOne(widget.dues[_paid]);
    if (mounted) {
      setState(() {
        _busy = false;
        _result = r;
        if (r.paid) _paid++;
      });
    }
  }

  Future<void> _rebook() async {
    widget.onDismiss?.call();
    await widget.onRebook?.call();
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    if (widget.dues.isEmpty) return const SizedBox.shrink();
    if (_allPaid) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              r?.message ?? kUnpaidPaidMessage,
              key: const Key('unpaid_pay_done'),
              style: TextStyle(
                color: SgColors.success,
                fontSize: SgText.sizeSmall,
              ),
            ),
          ),
          if (widget.onRebook != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('unpaid_rebook_button'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: _rebook,
                child: Text(
                  sgStringsNow().ltBookNow,
                  style: TextStyle(color: _gold, fontWeight: FontWeight.w600),
                ),
              ),
            ),
        ],
      );
    }
    final left = widget.dues.length - _paid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (r != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              r.paid ? sgStringsNow().msgPaidMoreToPay('$left') : r.message,
              key: Key(r.paid ? 'unpaid_pay_progress' : 'unpaid_pay_error'),
              style: TextStyle(
                color: r.paid ? SgColors.success : SgColors.danger,
                fontSize: SgText.sizeSmall,
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: widget.buttonKey ?? const Key('unpaid_pay_button'),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: _busy ? null : _tap,
            child: Text(
              widget.label?.call(widget.dues[_paid]) ??
                  widget.dues[_paid].payLabel,
              style: TextStyle(color: _gold, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}
