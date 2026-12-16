import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/widgets/safety_sheet.dart';

void main() {
  const trip = TripSafetyContext(
    tripId: '45',
    tripRef: 'HYD-261116-K7Q4',
    driverName: 'A Driver',
  );

  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return ctx;
  }

  testWidgets('trip details go to the system share sheet, text unchanged', (
    tester,
  ) async {
    final ctx = await pumpHost(tester);
    String? shared;
    await shareTripDetails(ctx, trip, share: (t) async => shared = t);
    expect(shared, trip.shareMessage());
    expect(shared, contains('Trip: HYD-261116-K7Q4'));
  });

  testWidgets('if the share sheet fails the details are copied', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final ctx = await pumpHost(tester);
    await shareTripDetails(ctx, trip, share: (_) async => throw Exception('x'));
    await tester.pump();
    expect(copied, trip.shareMessage());
    expect(find.byType(SnackBar), findsOneWidget);
  });
}
