import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_config.dart';
import 'sg_text.dart';
import 'sg_tokens.dart';
import 'trip_widgets.dart' show exactMoney;
import '../l10n/app_localizations.dart';
import '../l10n/current_strings.dart';

/// What cancelling now costs (`GET /ride/trip/<id>/cancel-preview/`): free, or the fee.
class CancelCost {
  const CancelCost({
    required this.free,
    this.fee,
    this.currency,
    this.freeReasons,
  });
  final bool free;
  final String? fee;
  final String? currency;

  /// Reason codes that cost nothing right now; null from an older server.
  final List<String>? freeReasons;

  /// True when [reason] costs nothing. Without `free_reasons` (older server):
  /// 'safety' always, 'no_show' while the driver has not reached the pickup.
  bool freeFor(String? reason, {required bool reachedPickup}) =>
      free ||
      (freeReasons ?? ['safety', if (!reachedPickup) 'no_show']).contains(
        reason,
      );

  /// "Cancelling now is free." (India; "Canceling" in the US) or
  /// "A cancellation fee of ₹50 applies."; null when unknown.
  String? line([AppLocalizations? strings]) {
    final l = strings ?? sgStringsNow();
    if (free) return l.cancelFreeNow;
    final n = double.tryParse(fee ?? '');
    if (n == null || n <= 0) return null;
    return l.cancelFeeApplies(exactMoney(n, currency));
  }
}

Future<CancelCost?> fetchCancelCost(
  String tripId, {
  http.Client? client,
}) async {
  try {
    final token = (await SharedPreferences.getInstance()).getString(
      'access_token',
    );
    final r = await (client ?? http.Client())
        .get(
          Uri.parse('${AppConfig.baseUrl}/ride/trip/$tripId/cancel-preview/'),
          headers: {if (token != null) 'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 8));
    if (r.statusCode != 200) return null;
    final body = jsonDecode(r.body);
    final d = body is Map && body['data'] is Map ? body['data'] as Map : body;
    if (d is! Map) return null;
    return CancelCost(
      free: d['free'] == true,
      fee: d['fee']?.toString(),
      currency: d['currency']?.toString(),
      freeReasons: d['free_reasons'] is List
          ? [for (final r in d['free_reasons'] as List) '$r']
          : null,
    );
  } catch (_) {
    return null;
  }
}

/// The fee still owed from an earlier cancel, which this booking will add to
/// the fare (`cancellation_due` of estimate-fare); null when there is none.
String? cancellationDueLine(
  Map<String, dynamic>? estimate, [
  AppLocalizations? strings,
]) {
  final due = estimate?['cancellation_due'];
  if (due is! Map) return null;
  final amount = double.tryParse('${due['amount'] ?? ''}');
  if (amount == null || amount <= 0) return null;
  return (strings ?? sgStringsNow()).earlierCancelFee(
    exactMoney(amount, due['currency']?.toString()),
  );
}

/// "Cancel this trip?" with what it costs: nothing is cancelled until the rider confirms.
Future<bool> confirmCancelTrip(
  BuildContext context,
  CancelCost? cost, {
  String? reason,
  bool reachedPickup = false,
}) async {
  final line =
      cost != null && cost.freeFor(reason, reachedPickup: reachedPickup)
      ? sgStringsNow().cancelFreeNow
      : cost?.line();
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          key: const Key('cancel_confirm_dialog'),
          backgroundColor: SgColors.bg200,
          title: Text(
            sgStringsNow().ltCancelThisTrip,
            style: TextStyle(color: SgColors.ink, fontWeight: FontWeight.w600),
          ),
          content: Text(
            line ?? 'Your driver will be told the trip is canceled.',
            key: const Key('cancel_confirm_cost'),
            style: SgText.body.copyWith(color: SgColors.inkMuted),
          ),
          actions: [
            TextButton(
              key: const Key('cancel_keep'),
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                sgStringsNow().ltKeepTrip,
                style: TextStyle(color: SgColors.goldText),
              ),
            ),
            TextButton(
              key: const Key('cancel_confirm'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                sgStringsNow().ltCancelTrip,
                style: TextStyle(color: SgColors.danger),
              ),
            ),
          ],
        ),
      ) ??
      false;
}
