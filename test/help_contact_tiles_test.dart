import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/screens/profile/help_support_screen.dart';
import 'package:saaradhigo_rider/screens/profile/report_problem_screen.dart';

/// 15 Dec RC walk: the two Contact Us tiles took an onTap and never used it, so tapping
/// "Report a problem" did nothing on a real phone.
void main() {
  testWidgets('"Report a problem" opens the ticket form', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: HelpSupportScreen()));
    await tester.pumpAndSettle();
    final tile = find.text('Report a problem');
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byType(ReportProblemScreen), findsOneWidget);
  });
}
