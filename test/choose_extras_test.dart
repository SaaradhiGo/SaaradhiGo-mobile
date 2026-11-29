// 29 Nov review: on "Choose a ride" each class says what tolls and fees its
// locked fare includes, and "Price details" opens the selected class's
// breakdown, also when no driver is nearby.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/ui/choose_ride_sheet.dart';
import 'package:saaradhigo_rider/widgets/fare_breakdown.dart';

import 'support/rider_ui_fixtures.dart';

Map<String, dynamic> quote(String fare, {List<Map<String, dynamic>>? extras}) =>
    {
      'estimated_fare': fare,
      'currency': 'INR',
      'drivers_nearby': false,
      'quote_id': 'q-1',
      'fare_lines': {'extras': extras ?? []},
    };

const toll = {
  'label': 'Toll (estimated): Outer Ring Road',
  'amount': '42.00',
  'on_behalf': true,
};

void main() {
  test('a class sums only its on-behalf extras', () {
    final o = RideOption.fromEstimate(
      'sedan',
      quote(
        '783.00',
        extras: [
          toll,
          {'label': 'Booking fee', 'amount': '10.00', 'on_behalf': false},
        ],
      ),
    )!;
    expect(o.extrasText, '₹42');
    expect(
      RideOption.fromEstimate('mini', quote('603.00'))!.extrasText,
      isNull,
    );
  });

  testWidgets('each class row says what it includes; Price details opens', (
    tester,
  ) async {
    var opened = 0;
    final options = RideOption.fromEstimates({
      'hatchback': quote('645.00', extras: [toll]),
      'sedan': quote('783.00', extras: [toll]),
    });
    await tester.pumpWidget(
      sgApp(
        ChooseRideSheet(
          options: options,
          selectedType: 'sedan',
          onSelect: (_) {},
          onConfirm: () {},
          paymentLabel: 'Cash',
          onPriceDetails: () => opened++,
        ),
      ),
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('ride_extras_sedan'))).data,
      'Includes ₹42 tolls & fees',
    );
    expect(find.byKey(const Key('ride_extras_hatchback')), findsOneWidget);
    expect(find.text('Price details · Sedan'), findsOneWidget);
    await tester.tap(find.byKey(const Key('choose_price_details')));
    expect(opened, 1);
  });

  testWidgets('the locked breakdown says Total and that only waiting adds', (
    tester,
  ) async {
    await tester.pumpWidget(
      sgApp(
        SingleChildScrollView(
          child: FareBreakdown(
            fareData: {
              ...quote('783.00', extras: [toll]),
              'fare_breakdown': {
                'base_fare': '60.00',
                'distance_fare': '681.00',
              },
              'fare_adjustments': [
                {
                  'code': 'trip_extra',
                  'label': 'Toll (estimated): Outer Ring Road',
                  'amount': '42.00',
                  'kind': 'tolled_road',
                },
              ],
              'waiting_terms': {'free_minutes': 3, 'per_minute_minor': 200},
            },
          ),
        ),
      ),
    );
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Estimated total'), findsNothing);
    expect(
      find.text('Locked. Only waiting past the free minutes can add to it.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('fare_on_behalf')), findsOneWidget);
    expect(find.byKey(const Key('fare_waiting_terms')), findsOneWidget);
  });
}
