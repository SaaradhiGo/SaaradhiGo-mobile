// Round 22 (owner): waiting above the US card hold is a second charge, and the
// receipt lists each charge under the total.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/services/models/trip_invoice.dart';
import 'package:saaradhigo_rider/widgets/invoice_card.dart';

Map<String, dynamic> _trip({List<Map<String, String>>? charges}) => {
  'invoice': {
    'title': 'Receipt',
    'currency': 'USD',
    'breakdown': {
      'lines': [
        {'label': 'Fare', 'amount': '28.82'},
        {'label': 'Waiting (4 min)', 'amount': '1.60'},
      ],
      'extras': <Map<String, String>>[],
      'tax': {'label': 'Sales tax', 'percent': '0', 'amount': '0'},
      'total': '30.42',
      'total_charged': '30.42',
      'charges': ?charges,
    },
  },
};

Future<void> _pump(WidgetTester tester, TripInvoice invoice) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: InvoiceLines(invoice: invoice)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('two card charges are listed under the total', (tester) async {
    final invoice = TripInvoice.fromTrip(
      _trip(
        charges: [
          {'label': 'Charged at trip end', 'amount': '28.82'},
          {'label': 'Second charge: waiting', 'amount': '1.60'},
        ],
      ),
    )!;
    expect(invoice.charges.length, 2);
    await _pump(tester, invoice);
    expect(find.byKey(const ValueKey('invoice_charge_0')), findsOneWidget);
    expect(find.byKey(const ValueKey('invoice_charge_1')), findsOneWidget);
    expect(find.text('Charged at trip end'), findsOneWidget);
    expect(find.text('Second charge: waiting'), findsOneWidget);
    expect(
      find.text(r'$1.60'),
      findsNWidgets(2),
    ); // the waiting line and its charge
  });

  testWidgets('one charge lists nothing extra', (tester) async {
    final invoice = TripInvoice.fromTrip(_trip())!;
    expect(invoice.charges, isEmpty);
    await _pump(tester, invoice);
    expect(find.byKey(const ValueKey('invoice_charge_0')), findsNothing);
  });
}
