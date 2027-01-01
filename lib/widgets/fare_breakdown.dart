/// Rider-facing fare transparency.
///
/// This was a finished widget sitting unrendered inside rider_flow_screens.dart
/// behind an `ignore_for_file: unused_element`. The booking screen showed a
/// rider one number per vehicle type and nothing about how it was reached, even
/// though `/ride/estimate-fare/` already returns the components.
///
/// It reads the server's numbers and does no arithmetic of its own. Fare
/// computation belongs on the server -- the backend comment on `estimate_fare`
/// is explicit that trusting client-supplied distance was the audit's primary
/// fare-tampering vector, and a second implementation here would be a second
/// answer to the same question.
///
/// Nothing on screen names an internal concept. A rider sees "Base fare" and
/// "Busy-time surcharge", never FarePricing, RateCard or fare_basis.
library;

import 'package:flutter/material.dart';

import '../ui/cancel_confirm.dart';
import '../utils/money.dart';

import '../ui/sg_tokens.dart';
import '../ui/sg_text.dart';
import '../l10n/current_strings.dart';

/// Formats a money value that may arrive as a String, an int or a double.
///
/// DRF serialises Decimal as a String by default, so a breakdown field is
/// usually `"42.50"` and occasionally a number. The previous version of this
/// widget compared `fareBreakdown['discount'] > 0` directly, which throws at
/// runtime the moment the server sends the String it actually sends.
/// [currencyCode] is an ISO 4217 code from the quote, not a symbol. The
/// parameter used to be `String currency = '₹'` -- a symbol with a hardcoded
/// Indian default -- which is the same mistake the booking screen made.
String? _money(dynamic raw, {String? currencyCode}) =>
    formatMoney(raw, currencyCode);

/// Whom a toll or airport fee is collected for (27 Nov). The server's own words
/// when the quote carries them (`fare_lines.extras[].note`), else the same rule.
String _onBehalfNote(Map raw, Map<String, dynamic>? fareData) {
  final lines = fareData?['fare_lines'];
  final extras = lines is Map ? lines['extras'] : null;
  if (extras is List) {
    for (final e in extras) {
      if (e is Map &&
          e['label'] == raw['label'] &&
          (e['note'] ?? '').toString().isNotEmpty) {
        return e['note'].toString();
      }
    }
  }
  final kind = (raw['kind'] ?? '').toString();
  final remitTo = (raw['remit_to'] ?? '').toString();
  final permit =
      raw['collection'] == 'platform_remits' ||
      (kind == 'permit' && (raw['collection'] ?? '') == '');
  if (permit && remitTo.isNotEmpty) {
    return 'Collected on behalf of $remitTo. SaaradhiGo pays it.';
  }
  if (kind == 'toll_plaza' || kind == 'tolled_road') {
    return 'Collected on behalf of the toll operator. Your driver pays it at the plaza.';
  }
  if (kind == 'venue') {
    return 'Collected on behalf of the venue. Your driver pays it at the gate.';
  }
  return 'Collected on behalf of the airport. Your driver pays it at the gate.';
}

/// True only when [raw] parses to a number strictly greater than zero.
bool _isPositive(dynamic raw) {
  if (raw == null) return false;
  final value = raw is num ? raw.toDouble() : double.tryParse(raw.toString());
  return value != null && value > 0;
}

/// A single labelled amount.
class FareLine extends StatelessWidget {
  const FareLine(
    this.label,
    this.value, {
    super.key,
    Color? color,
    this.bold = false,
    this.note,
  }) : _color = color;

  final String label;
  final String value;
  final Color? _color;
  Color get color => _color ?? SgColors.ink;
  final bool bold;

  /// Optional smaller line under the label, for explaining a charge rather
  /// than leaving the rider to guess what it is.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: color,
      fontSize: bold ? SgText.sizeTitle : SgText.sizeBody,
      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: style),
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      note!,
                      style: TextStyle(
                        color: SgColors.inkMuted,
                        fontSize: SgText.sizeSmall,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(value, style: style),
        ],
      ),
    );
  }
}

/// The breakdown panel.
///
/// [fareData] is a `/ride/estimate-fare/` response or a trip detail payload.
/// Both carry `estimated_fare`/`total_fare` and a `fare_breakdown` map.
///
/// Every line is null-guarded, so a field the server does not send simply does
/// not appear rather than rendering a zero the rider would read as a real
/// charge. `waiting_fare` and `taxes` are not in the quote response today; they
/// will render the day it includes them, with no change here.
class FareBreakdown extends StatelessWidget {
  const FareBreakdown({super.key, this.fareData, this.showHeading = true});

  final Map<String, dynamic>? fareData;
  final bool showHeading;

  @override
  Widget build(BuildContext context) {
    final breakdown = fareData?['fare_breakdown'] as Map<String, dynamic>?;
    // One currency for the whole panel: every line in a quote is denominated
    // in the currency of that quote.
    final currencyCode = fareData?['currency'] as String?;
    final total = formatServerMoney(
      fareData?['total_fare'] ?? fareData?['estimated_fare'],
      currencyCode,
    );

    final lines = <Widget>[];

    void add(String label, dynamic raw, {String? note, Color? color}) {
      final formatted = _money(raw, currencyCode: currencyCode);
      if (formatted == null) return;
      lines.add(
        FareLine(label, formatted, note: note, color: color ?? SgColors.ink),
      );
    }

    if (breakdown != null) {
      add('Base fare', breakdown['base_fare'], note: 'Charged on every trip');
      add(
        'Distance',
        breakdown['distance_fare'],
        note: 'For the distance travelled',
      );
      add('Time', breakdown['time_fare'], note: 'For the time the trip takes');
      add(
        'Waiting',
        breakdown['waiting_fare'],
        note: 'If your driver waits at pickup',
      );
      add('Taxes and fees', breakdown['taxes']);

      // Surge is disclosed, not hidden. A rider paying more for demand is
      // entitled to be told, and India's Motor Vehicles Aggregator Guidelines
      // 2020 both cap surge and require it to be shown. The multiplier is never
      // printed: a rounded "1.3x" would not match the amount (the real factor
      // is e.g. 1.26). The amount line comes from the server's `surge`
      // adjustment; this note only stands in when the server sent none.
      final surge = breakdown['surge_multiplier'];
      final surgeValue = surge is num
          ? surge.toDouble()
          : double.tryParse(surge?.toString() ?? '');
      final hasSurgeAmount =
          (fareData?['fare_adjustments'] is List) &&
          (fareData!['fare_adjustments'] as List).any(
            (a) => a is Map && a['code'] == 'surge',
          );
      if (surgeValue != null && surgeValue > 1.0 && !hasSurgeAmount) {
        lines.add(
          FareLine(
            'Busy-time surcharge',
            '',
            note: 'Demand is high right now, so fares are raised',
            color: SgColors.goldText,
          ),
        );
      }

      // A minimum fare that has kicked in is the difference between the rider's
      // arithmetic and ours, so it gets said out loud -- but only once. When the
      // server sends an explicit `minimum_fare` adjustment with the actual uplift,
      // that line is strictly better than this valueless flag, so this one stands
      // down rather than showing the same fact twice.
      final adjustmentCodes = <String>{
        for (final a
            in (fareData?['fare_adjustments'] is List
                ? fareData!['fare_adjustments'] as List
                : const []))
          if (a is Map && a['code'] != null) a['code'].toString(),
      };
      if (breakdown['min_fare_applied'] == true &&
          !adjustmentCodes.contains('minimum_fare')) {
        lines.add(
          const FareLine(
            'Minimum fare applied',
            '',
            note: 'Short trips are charged a minimum',
          ),
        );
      }

      // Named adjustment lines from the server that close the gap between the
      // metered components and the amount charged.
      //
      // Without these the panel showed base + distance + time beside a total they
      // did not sum to -- QA trip 45 displayed 60.00 + 55.59 + 19.62 next to a
      // charged 135.22. A rider who adds up an itemised fare and gets a different
      // number has been handed a reason to distrust the whole receipt.
      //
      // The server decides what these are and what they are called; this widget
      // renders them and does no arithmetic of its own.
      final adjustments = fareData?['fare_adjustments'];
      // 27 Nov (trip charges): tolls and airport fees, grouped below.
      final onBehalf = <Map>[];
      if (adjustments is List) {
        for (final raw in adjustments) {
          if (raw is! Map) continue;
          final amount = _money(raw['amount'], currencyCode: currencyCode);
          if (amount == null) continue;
          if (raw['code'] == 'trip_extra') {
            onBehalf.add(raw);
            continue;
          }
          final label = (raw['label'] ?? raw['code'] ?? 'Adjustment')
              .toString();
          final code = (raw['code'] ?? '').toString();
          lines.add(
            FareLine(
              label,
              amount,
              note: code == 'rounding'
                  ? (currencyCode?.toUpperCase() == 'USD'
                        ? 'Rounded to the nearest cent'
                        : 'Rounded to the nearest paisa')
                  : (code == 'minimum_fare'
                        ? 'Short trips are charged a minimum'
                        : (code == 'tax' || code == 'per_trip_fee'
                              ? 'Collected and remitted by SaaradhiGo'
                              : null)),
              color: code == 'surge' ? SgColors.goldText : SgColors.ink,
            ),
          );
        }
      }

      if (onBehalf.isNotEmpty) {
        final sum = onBehalf.fold<double>(
          0,
          (t, x) => t + (double.tryParse(x['amount'].toString()) ?? 0),
        );
        lines.add(
          FareLine(
            'Collected on behalf of others',
            _money(sum, currencyCode: currencyCode) ?? '',
            note: 'Locked when you book: it does not change on the way',
            key: const Key('fare_on_behalf'),
          ),
        );
        for (final raw in onBehalf) {
          lines.add(
            FareLine(
              (raw['label'] ?? 'Trip charge').toString(),
              _money(raw['amount'], currencyCode: currencyCode) ?? '',
              note: _onBehalfNote(raw, fareData),
            ),
          );
        }
      }

      // Promotions are not live. `_isPositive` means an inactive promo sending
      // "0.00" cannot render a "Promo discount" line worth nothing, which would
      // read as a broken promise.
      if (_isPositive(breakdown['discount'])) {
        lines.add(
          FareLine(
            'Promo discount',
            '\u2212${_money(breakdown['discount'], currencyCode: currencyCode)}',
            color: SgColors.goldText,
          ),
        );
      }

      // US (additive tax): the sales tax and the per-trip regulatory fee are
      // added on top of the fare and are collected and remitted by SaaradhiGo.
      // They are shown apart from the fare, never as part of it. India's
      // quotes carry `tax_mode: inclusive`, which adds no line here.
      if (breakdown['tax_mode']?.toString() == 'additive') {
        const note = 'Collected and remitted by SaaradhiGo';
        // The server names these itself in `fare_adjustments` (the zone's own
        // fee label, e.g. "Booking fee"); then they are already listed above.
        // US QA trip TV-261211-YCPG (11 Dec) showed the $1.50 fee twice, as
        // "Booking fee (QA test)" and "Regulatory fee", beside a $25.15 total.
        if (_isPositive(breakdown['tax_amount']) &&
            !adjustmentCodes.contains('tax')) {
          final label =
              (breakdown['tax_label']?.toString().trim().isNotEmpty ?? false)
              ? breakdown['tax_label'].toString()
              : 'Sales tax';
          final pct = breakdown['tax_percent']?.toString();
          add(
            pct == null || pct.isEmpty ? label : '$label ($pct%)',
            breakdown['tax_amount'],
            note: note,
          );
        }
        if (_isPositive(breakdown['per_trip_fee']) &&
            !adjustmentCodes.contains('per_trip_fee')) {
          add('Regulatory fee', breakdown['per_trip_fee'], note: note);
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showHeading)
          Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text(
              sgStringsNow().ltFareDetails,
              style: TextStyle(
                color: SgColors.ink,
                fontSize: SgText.sizeBody,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ...lines,
        if (lines.isNotEmpty) Divider(color: SgColors.lineStrong, height: 20),
        FareLine(
          (fareData?['quote_id']?.toString() ?? '').isNotEmpty
              ? 'Total'
              : 'Estimated total',
          total ?? '—',
          bold: true,
        ),
        if (cancellationDueLine(fareData) case final due?)
          Padding(
            key: const Key('fare_cancel_due'),
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              due,
              style: TextStyle(
                color: SgColors.ink,
                fontSize: SgText.sizeSmall,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        if (_waitingWords(fareData, currencyCode) case final words?)
          Padding(
            key: const Key('fare_waiting_terms'),
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              words,
              style: TextStyle(
                color: SgColors.ink,
                fontSize: SgText.sizeSmall,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            // 29 Nov: a quote with a quote_id is the locked fare.
            (fareData?['quote_id']?.toString() ?? '').isNotEmpty
                ? 'Locked. Only waiting past the free minutes can add to it.'
                : 'An estimate. The final fare can change if the route or '
                      'waiting time does.',
            style: TextStyle(
              color: SgColors.inkMuted,
              fontSize: SgText.sizeSmall,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

/// The waiting terms locked with the quote (27 Nov), in the rider's words.
String? _waitingWords(Map<String, dynamic>? fareData, String? currencyCode) {
  final w = fareData?['waiting_terms'];
  if (w is! Map) return null;
  final per = w['per_minute_minor'];
  final perValue = per is num ? per : num.tryParse(per?.toString() ?? '');
  if (perValue == null || perValue <= 0) return null;
  final rate = _money(perValue / 100, currencyCode: currencyCode);
  return sgStringsNow().waitingTerms('${w['free_minutes'] ?? 0}', rate ?? '');
}

/// Shows [FareBreakdown] in a bottom sheet.
Future<void> showFareBreakdownSheet(
  BuildContext context,
  Map<String, dynamic>? fareData,
) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SgColors.bg200,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: SingleChildScrollView(child: FareBreakdown(fareData: fareData)),
      ),
    ),
  );
}
