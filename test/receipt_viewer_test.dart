// The receipt opens inside the app: bytes from our own server, a viewer with
// Share and Download, and no storage link or external launch anywhere.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:saaradhigo_rider/screens/home/precise_pickup_screen.dart';
import 'package:saaradhigo_rider/screens/receipt/receipt_viewer_screen.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';

RideService _service(http.Response Function(http.Request) answer) =>
    RideService(client: MockClient((r) async => answer(r)));

void main() {
  group('receipt service', () {
    test('returns the bytes and the server file name', () async {
      late http.Request seen;
      final svc = _service((r) {
        seen = r;
        return http.Response.bytes(
          [0x25, 0x50, 0x44, 0x46],
          200,
          headers: {
            'content-type': 'application/pdf',
            'content-disposition': 'inline; filename="SG-2026-0042.pdf"',
          },
        );
      });
      final f = await svc.getReceiptFile('tok', '42');
      expect(f.bytes, [0x25, 0x50, 0x44, 0x46]);
      expect(f.fileName, 'SG-2026-0042.pdf');
      expect(seen.url.path, endsWith('/ride/trip/42/receipt/file/'));
      expect(seen.headers['Authorization'], 'Bearer tok');
    });

    test('file name falls back and is made safe', () {
      expect(receiptFileName(null, '9'), 'receipt-9.pdf');
      expect(receiptFileName('inline; filename="../x"', '9'), 'receipt-9.pdf');
      expect(receiptFileName('inline; filename="a b"', '9'), 'a_b.pdf');
    });

    test('a held receipt carries the server message', () async {
      final svc = _service(
        (r) => http.Response(
          jsonEncode({
            'success': false,
            'error': {'code': 'RECEIPT_HELD', 'message': 'On hold.'},
          }),
          409,
        ),
      );
      try {
        await svc.getReceiptFile('t', '1');
        fail('should throw');
      } on ReceiptException catch (e) {
        expect(e.code, 'RECEIPT_HELD');
        expect(e.message, 'On hold.');
      }
    });

    test('not found and unavailable carry no server text', () async {
      for (final code in ['NOT_FOUND', 'PDF_UNAVAILABLE']) {
        final svc = _service(
          (r) => http.Response(
            jsonEncode({
              'error': {'code': code, 'message': 'raw'},
            }),
            404,
          ),
        );
        await expectLater(
          svc.getReceiptFile('t', '1'),
          throwsA(
            isA<ReceiptException>()
                .having((e) => e.code, 'code', code)
                .having((e) => e.message, 'message', isNull),
          ),
        );
      }
    });

    test('a dead network is a ReceiptException', () async {
      final svc = RideService(
        client: MockClient((r) async => throw const SocketException('x')),
      );
      await expectLater(
        svc.getReceiptFile('t', '1'),
        throwsA(isA<ReceiptException>()),
      );
    });
  });

  group('viewer screen', () {
    Widget host({
      Future<void> Function(File)? share,
      Future<bool> Function(Uint8List, String)? save,
    }) => MaterialApp(
      home: ReceiptViewerScreen(
        bytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'r.pdf',
        viewerBuilder: (_) => const Text('PDF PAGE'),
        shareFile: share,
        saveBytes: save,
      ),
    );

    testWidgets('has Share and Download', (t) async {
      await t.pumpWidget(host());
      expect(find.byKey(const Key('receipt_share')), findsOneWidget);
      expect(find.byKey(const Key('receipt_download')), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
    });

    testWidgets('Share hands over a temp file that is removed on close', (
      t,
    ) async {
      File? shared;
      await t.pumpWidget(
        host(
          share: (f) async {
            shared = f;
          },
        ),
      );
      await t.runAsync(() async {
        await t.tap(find.byKey(const Key('receipt_share')));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await t.pump();
      expect(shared, isNotNull);
      expect(shared!.existsSync(), isTrue);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      expect(shared!.existsSync(), isFalse);
    });

    testWidgets('Download saves the bytes and says so', (t) async {
      Uint8List? saved;
      await t.pumpWidget(
        host(
          save: (b, n) async {
            saved = b;
            return true;
          },
        ),
      );
      await t.tap(find.byKey(const Key('receipt_download')));
      await t.pump();
      expect(saved, [1, 2, 3]);
      expect(find.text('Receipt saved.'), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
    });
  });

  test('no storage link or external launch is left for receipts', () {
    for (final path in [
      'lib/screens/home/rider_flow_screens.dart',
      'lib/services/ride_service.dart',
      'lib/screens/receipt/receipt_viewer_screen.dart',
    ]) {
      final src = File(path).readAsStringSync();
      expect(src.contains('pdf_url'), isFalse, reason: path);
      expect(src.contains('getReceiptPdfUrl'), isFalse, reason: path);
      expect(src.contains('amazonaws'), isFalse, reason: path);
    }
    final flow = File(
      'lib/screens/home/rider_flow_screens.dart',
    ).readAsStringSync();
    expect(flow.contains('launchUrl'), isFalse);
  });

  test('the ticket map is fitted to pickup and drop, pickup centred', () {
    const pickup = LatLng(17.40, 78.48);
    const drop = LatLng(17.45, 78.55);
    final pts = ticketFitPoints(pickup, drop);
    expect(pts, contains(drop));
    expect(pts, contains(pickup));
    final lats = pts.map((p) => p.latitude);
    final lngs = pts.map((p) => p.longitude);
    expect(
      (lats.reduce((a, b) => a > b ? a : b) +
              lats.reduce((a, b) => a < b ? a : b)) /
          2,
      closeTo(pickup.latitude, 1e-9),
    );
    expect(
      (lngs.reduce((a, b) => a > b ? a : b) +
              lngs.reduce((a, b) => a < b ? a : b)) /
          2,
      closeTo(pickup.longitude, 1e-9),
    );
  });
}
