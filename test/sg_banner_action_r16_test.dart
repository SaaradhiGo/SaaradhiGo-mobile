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

  testWidgets(
    'an action banner with long text stays below the status bar (round 16)',
    (tester) async {
      // Samsung A-series portrait: 360 x 800 logical, 24 px status bar.
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: 72);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showSgBanner(
                  context,
                  'Location is off for SaaradhiGo. Turn it on in Settings.',
                  actionLabel: 'Open settings',
                  onAction: () {},
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      // The visible card, not the SnackBar with its parking margin.
      final banner = tester.getRect(
        find
            .descendant(
              of: find.byKey(const Key('sg_banner')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(banner.top, greaterThanOrEqualTo(24));
      final action = tester.getRect(find.byKey(const Key('sg_banner_action')));
      // The action sits beside the text, not on a line of its own under it.
      expect(action.bottom, lessThanOrEqualTo(banner.bottom));
      expect(banner.height, lessThanOrEqualTo(kSgBannerActionHeight));
    },
  );
}
