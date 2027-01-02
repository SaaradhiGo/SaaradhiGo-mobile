// Round 23 phone proof: "Riding: Sam QA · Standard · Card" was cut to "Riding: Sam QA · ..." on the
// arriving card. The passenger now has a line of their own; class and payment keep the fare row.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/ui/trip_t2_widgets.dart';

void main() {
  testWidgets(
    'the passenger has their own line and the fare row keeps class and payment',
    (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ArrivingT2Sheet(
                headline: 'Ravi is on the way',
                ridingLine: 'Riding: Sam QA',
                fareLine: 'Standard · Card',
                fareText: r'$29.03',
                lockedLabel: 'Locked',
                driver: const SizedBox(),
                pinPanel: null,
                actions: const [],
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('arriving_riding')), findsOneWidget);
      expect(find.text('Riding: Sam QA'), findsOneWidget);
      expect(find.text('Standard · Card'), findsOneWidget);
      // The fare row no longer carries the passenger (the test font is too wide to measure cut-off).
      expect(
        find.descendant(
          of: find.byKey(const Key('arriving_fare')),
          matching: find.textContaining('Riding'),
        ),
        findsNothing,
      );
    },
  );

  testWidgets('no passenger line when the rider rides', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ArrivingT2Sheet(
            headline: 'Ravi is on the way',
            fareLine: 'Mini · Cash',
            fareText: '₹111',
            driver: const SizedBox(),
            pinPanel: null,
            actions: const [],
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('arriving_riding')), findsNothing);
  });
}
