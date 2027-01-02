import 'package:flutter/material.dart';

import '../services/models/trip_invoice.dart';
import '../ui/sg_text.dart';
import '../ui/sg_tokens.dart';
import '../ui/appearance_settings.dart' show sgStrings;
import '../ui/trip_widgets.dart' show receiptMoney;

/// The receipt (or tax invoice) for a finished trip, issued by the market's
/// legal entity. Tax lines only when the server says tax is shown.
class InvoiceCard extends StatelessWidget {
  const InvoiceCard({super.key, required this.invoice});

  final TripInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final i = invoice;
    return Container(
      key: const Key('invoice_card'),
      padding: EdgeInsets.all(SgSpace.s4),
      decoration: BoxDecoration(
        color: SgColors.bg100,
        borderRadius: BorderRadius.circular(SgRadius.md),
        border: Border.all(color: SgColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(i.title, key: const Key('invoice_title'), style: SgText.title),
          if (i.number.isNotEmpty) Text(i.number, style: SgText.caption),
          SizedBox(height: SgSpace.s2),
          if (i.companyName.isNotEmpty)
            Text(
              i.companyName,
              key: const Key('invoice_company'),
              style: SgText.body.copyWith(fontWeight: FontWeight.w600),
            ),
          for (final line in [
            i.companyAddress,
            if (i.gstin.isNotEmpty) 'GSTIN ${i.gstin}',
            if (i.cin.isNotEmpty) 'CIN ${i.cin}',
            i.supportPhone,
            i.supportEmail,
          ])
            if (line.isNotEmpty) Text(line, style: SgText.caption),
          SizedBox(height: SgSpace.s3),
          InvoiceLines(invoice: i),
        ],
      ),
    );
  }
}

/// The money lines of a receipt: fare, waiting, fees, tax, tip and totals, as
/// the server wrote them. Also what "How it adds up" opens to.
class InvoiceLines extends StatelessWidget {
  const InvoiceLines({super.key, required this.invoice});

  final TripInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final i = invoice;
    // A negative line ("Rounding") reads "−₹0.10", never "₹-0.10".
    String money(String? v) {
      final n = v == null ? null : double.tryParse(v);
      if (n == null) return v ?? '';
      return n < 0
          ? '−⁠${receiptMoney(-n, i.currency)}'
          : receiptMoney(n, i.currency);
    }

    Widget row(String label, String? amount, {bool bold = false}) => Padding(
      padding: EdgeInsets.only(bottom: SgSpace.s1),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: SgText.body.copyWith(
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          // An amount never wraps ("−$29.58" on one line).
          Text(
            money(amount),
            softWrap: false,
            style: SgText.body.copyWith(
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final l in i.lines) row(l.label, l.amount),
        if (i.taxShown) ...[
          if (i.taxable != null)
            row(sgStrings(context).invTaxableValue, i.taxable),
          if (i.taxAmount != null)
            row(
              i.taxIncluded
                  ? sgStrings(context).invIncluded(i.taxLabel)
                  : i.taxLabel,
              i.taxAmount,
            ),
        ],
        for (final l in i.extras.where((x) => !x.onBehalf))
          row(l.label, l.amount),
        // 27 Nov (trip charges): tolls and airport fees, and whom each is for.
        if (i.extras.any((x) => x.onBehalf)) ...[
          KeyedSubtree(
            key: const Key('invoice_on_behalf'),
            child: row(
              i.onBehalfTitle,
              i.extras
                  .where((x) => x.onBehalf)
                  .fold<double>(
                    0,
                    (t, x) => t + (double.tryParse(x.amount) ?? 0),
                  )
                  .toStringAsFixed(2),
              bold: true,
            ),
          ),
          for (final l in i.extras.where((x) => x.onBehalf)) ...[
            row(l.label, l.amount),
            if (l.note.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: SgSpace.s1),
                child: Text(l.note, style: SgText.caption),
              ),
          ],
        ],
        if (i.total != null)
          row(sgStrings(context).invRideTotal, i.total, bold: true),
        if ((double.tryParse(i.tip ?? '') ?? 0) > 0)
          row(sgStrings(context).invTip, i.tip),
        if (i.totalCharged != null && i.totalCharged != i.total)
          row(sgStrings(context).invTotalCharged, i.totalCharged, bold: true),
        // Round 22: the waiting above the card hold was a second charge.
        for (final (n, c) in i.charges.indexed)
          KeyedSubtree(
            key: ValueKey('invoice_charge_$n'),
            child: row(c.label, c.amount),
          ),
        for (final r in i.refunds)
          Padding(
            key: const Key('invoice_refund'),
            padding: EdgeInsets.only(bottom: SgSpace.s1),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    r.date.isEmpty ? r.label : '${r.label} · ${r.date}',
                    style: SgText.body,
                  ),
                ),
                Text(
                  '\u2212\u2060${money(r.amount)}',
                  softWrap: false,
                  style: SgText.body,
                ),
              ],
            ),
          ),
        if (i.netCharged != null && i.refunds.isNotEmpty)
          KeyedSubtree(
            key: const Key('invoice_net_charged'),
            child: row(
              sgStrings(context).invNetCharged,
              i.netCharged,
              bold: true,
            ),
          ),
      ],
    );
  }
}
