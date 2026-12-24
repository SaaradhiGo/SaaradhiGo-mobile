// "Your rides": a completed trip opens its receipt in the in-app viewer; a
// cancelled one does not.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/providers/unpaid_trips_provider.dart';
import 'package:saaradhigo_rider/screens/home/history_screen.dart';
import 'package:saaradhigo_rider/screens/receipt/receipt_viewer_screen.dart';
import 'package:saaradhigo_rider/services/models/trip_model.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';

Trip _trip(int id, String status) =>
    Trip(id: id, pickupAddress: 'A', destinationAddress: 'B', status: status);

Widget _host(Trip t, RideService svc) => Provider<UnpaidTripsProvider?>.value(
  value: null,
  child: MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: HistoryRideCard(
        trip: t,
        rideService: svc,
        accessToken: () async => 'tok',
      ),
    ),
  ),
);

void main() {
  tearDown(() => debugReceiptPdfBuilder = null);

  testWidgets('a completed trip opens its receipt', (tester) async {
    debugReceiptPdfBuilder = (_) => const Text('PDF PAGE');
    final paths = <String>[];
    final svc = RideService(
      client: MockClient((r) async {
        paths.add(r.url.path);
        return http.Response.bytes(
          Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
          200,
          headers: {'content-type': 'application/pdf'},
        );
      }),
    );
    await tester.pumpWidget(_host(_trip(42, 'completed'), svc));
    await tester.tap(find.byKey(const Key('open_receipt_42')));
    await tester.pumpAndSettle();
    expect(paths.single, endsWith('/ride/trip/42/receipt/file/'));
    expect(find.byType(ReceiptViewerScreen), findsOneWidget);
  });

  testWidgets('a held receipt shows the server message, no viewer', (
    tester,
  ) async {
    final svc = RideService(
      client: MockClient(
        (r) async => http.Response(
          jsonEncode({
            'success': false,
            'error': {'code': 'RECEIPT_HELD', 'message': 'On hold.'},
          }),
          409,
        ),
      ),
    );
    await tester.pumpWidget(_host(_trip(7, 'completed'), svc));
    await tester.tap(find.byKey(const Key('open_receipt_7')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ReceiptViewerScreen), findsNothing);
    expect(find.text('On hold.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a cancelled trip is not tappable', (tester) async {
    var calls = 0;
    final svc = RideService(
      client: MockClient((r) async {
        calls++;
        return http.Response('', 404);
      }),
    );
    await tester.pumpWidget(_host(_trip(9, 'cancelled'), svc));
    expect(find.byKey(const Key('open_receipt_9')), findsNothing);
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.byType(ReceiptViewerScreen), findsNothing);
  });
}
