import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

  testWidgets('an action banner leaves by itself', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSgBanner(
                context,
                'New message from your driver',
                actionLabel: 'Open',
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
    await tester.pump(kSgBannerActionDuration + const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg_banner')), findsNothing);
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
    },
  );

  testWidgets('a long error is read whole, below the status bar (round 19)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 72);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const message =
        'Too many tries. Try again in an hour, or contact support from the '
        'Help screen if you still cannot sign in.';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSgBanner(context, message, error: true),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    final text = tester.renderObject<RenderParagraph>(find.text(message));
    expect(text.didExceedMaxLines, isFalse);
    expect(
      tester.getRect(find.text(message)).top,
      greaterThanOrEqualTo(24),
    );
  });

  for (final navBar in [0.0, 48.0]) {
    testWidgets('banners clear the status bar with a ${navBar.toInt()} dp '
        'navigation bar', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = FakeViewPadding(top: 84, bottom: navBar * 3);
      tester.view.viewPadding = FakeViewPadding(top: 84, bottom: navBar * 3);
      addTearDown(tester.view.reset);
      for (final action in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showSgBanner(
                    context,
                    'Location is off for SaaradhiGo. Turn it on in Settings.',
                    actionLabel: action ? 'Open settings' : null,
                    onAction: action ? () {} : null,
                  ),
                  child: const Text('go'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('go'));
        await tester.pumpAndSettle();
        final card = tester.getRect(
          find
              .descendant(
                of: find.byKey(const Key('sg_banner')),
                matching: find.byType(Material),
              )
              .first,
        );
        // Below the 28 dp status bar, and still near the top of the screen.
        expect(card.top, greaterThanOrEqualTo(28), reason: 'action=$action');
        expect(card.top, lessThan(80), reason: 'action=$action');
        ScaffoldMessenger.of(
          tester.element(find.text('go')),
        ).removeCurrentSnackBar();
        await tester.pumpAndSettle();
      }
    });
  }
}
