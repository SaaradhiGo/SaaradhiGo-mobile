// The summary after a trip ends: the fare and how it was paid, the driver and
// car, "View receipt" (shown inside the app), the rating, and Done.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:saaradhigo_rider/screens/home/rider_flow_screens.dart';
import 'package:saaradhigo_rider/screens/receipt/receipt_viewer_screen.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';

void main() {
  late List<Uri> requested;

  setUp(() {
    requested = [];
  });

  Widget host({int receiptStatus = 200}) {
    final client = MockClient((r) async {
      requested.add(r.url);
      return http.Response(
        receiptStatus == 200
            ? String.fromCharCodes([0x25, 0x50, 0x44, 0x46])
            : jsonEncode({
                'success': false,
                'error': {
                  'code': receiptStatus == 409 ? 'RECEIPT_HELD' : 'NOT_FOUND',
                  'message': 'Receipt is on hold for review.',
                },
              }),
        receiptStatus,
        headers: receiptStatus == 200
            ? {
                'content-type': 'application/pdf',
                'content-disposition': 'inline; filename="SG-77.pdf"',
              }
            : {'content-type': 'application/json'},
      );
    });
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => RateReviewDriverScreen(
            tripId: '77',
            driverName: 'Ravi Kumar',
            vehicleLine: 'White Maruti Suzuki Dzire · TS09AB1234',
            fareText: '₹132.00',
            method: 'cash',
            detail: 'Inorbit Mall · 9:41 pm',
            rideService: RideService(client: client),
            accessToken: () async => 'tok',
          ),
        ),
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('HOME SCREEN')),
        ),
      ],
    );
    return MaterialApp.router(routerConfig: router);
  }

  testWidgets('shows fare, how it was paid, driver and car', (t) async {
    await t.pumpWidget(host());
    await t.pumpAndSettle();
    expect(find.text('₹132.00'), findsOneWidget);
    expect(find.text('PAID BY CASH'), findsOneWidget);
    expect(find.byKey(const Key('summary_driver_name')), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsOneWidget);
    expect(find.text('White Maruti Suzuki Dzire · TS09AB1234'), findsOneWidget);
    expect(find.byKey(const Key('view_receipt')), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('HOME SCREEN'), findsNothing);
  });

  testWidgets('View receipt opens the in-app viewer', (t) async {
    debugReceiptPdfBuilder = (_) => const Text('PDF PAGE');
    addTearDown(() => debugReceiptPdfBuilder = null);
    await t.pumpWidget(host());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('view_receipt')));
    await t.pumpAndSettle();
    expect(requested.single.path, endsWith('/ride/trip/77/receipt/file/'));
    expect(find.byType(ReceiptViewerScreen), findsOneWidget);
    expect(find.text('PDF PAGE'), findsOneWidget);
  });

  testWidgets('a held receipt shows the server message', (t) async {
    await t.pumpWidget(host(receiptStatus: 409));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('view_receipt')));
    await t.pumpAndSettle();
    expect(find.byType(ReceiptViewerScreen), findsNothing);
    expect(find.text('Receipt is on hold for review.'), findsOneWidget);
  });

  testWidgets('a receipt that is not ready says so, opens nothing', (t) async {
    await t.pumpWidget(host(receiptStatus: 404));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('view_receipt')));
    await t.pumpAndSettle();
    expect(find.byType(ReceiptViewerScreen), findsNothing);
    expect(find.text('The receipt is not ready yet.'), findsOneWidget);
  });

  testWidgets('Done goes home', (t) async {
    t.view.physicalSize = const Size(1200, 3600);
    addTearDown(t.view.reset);
    await t.pumpWidget(host());
    await t.pumpAndSettle();
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(find.text('HOME SCREEN'), findsOneWidget);
  });
}
