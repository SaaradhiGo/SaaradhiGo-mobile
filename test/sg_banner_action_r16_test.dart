import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/ui/sg_banner.dart';

void main() {
  testWidgets('a banner can carry an Open settings action (round 16)', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSgBanner(
                context,
                'Location is off for SaaradhiGo.',
                actionLabel: 'Open settings',
                onAction: () => tapped++,
              ),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg_banner_action')));
    expect(tapped, 1);
  });
}
