/// The notifications inbox (23 Dec redesign): grouped by day, sentence-case
/// titles, an unread dot, no date repeated on every row.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/screens/home/notification_screen.dart';
import 'package:saaradhigo_rider/services/models/notification_model.dart';

NotificationModel n(
  int id,
  DateTime at, {
  bool read = true,
  String? title,
  String? message,
}) => NotificationModel(
  id: id,
  title: title ?? 'Ride canceled',
  message: message ?? 'Your ride has been canceled.',
  isRead: read,
  createdAt: at,
);

void main() {
  final now = DateTime(2026, 12, 23, 9);

  test('rows are grouped under Today, Yesterday and a date', () {
    final rows = notificationRows([
      n(1, DateTime(2026, 12, 23, 8)),
      n(2, DateTime(2026, 12, 23, 7)),
      n(3, DateTime(2026, 12, 22, 20, 26)),
      n(4, DateTime(2026, 12, 19, 10)),
      n(5, DateTime(2025, 12, 30, 10)),
    ], now);
    final headers = [for (final r in rows) ?r.day];
    expect(headers, ['Today', 'Yesterday', 'Sat, Dec 19', 'Dec 30, 2025']);
    final items = [
      for (final r in rows)
        if (r.notification != null) r,
    ];
    // Only the first of the two "Today" rows has a divider under it.
    expect(
      [for (final r in items) r.dividerBelow],
      [true, false, false, false, false],
    );
  });

  test('old Title Case titles show in sentence case; acronyms stay', () {
    expect(sentenceCaseTitle('Ride Cancelled'), 'Ride cancelled');
    expect(
      sentenceCaseTitle('Your QA Receipt Is Ready'),
      'Your QA receipt is ready',
    );
    expect(sentenceCaseTitle('Ride canceled'), 'Ride canceled');
  });

  test('icons follow what the message is about', () {
    expect(notificationIcon(n(1, now)), Icons.close_rounded);
    expect(
      notificationIcon(
        n(2, now, title: 'Charged to your card', message: r'\$18.80'),
      ),
      Icons.receipt_long_outlined,
    );
    expect(
      notificationIcon(
        n(3, now, title: 'Your driver is arriving', message: 'Silver Camry'),
      ),
      Icons.directions_car_outlined,
    );
  });

  testWidgets('a row shows the time like 8:26 PM, no date line, and a dot '
      'only while unread', (tester) async {
    final at = DateTime(2026, 12, 22, 20, 26);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              NotificationRow(
                notification: n(1, at, read: false),
                onTap: () {},
              ),
              NotificationRow(notification: n(2, at), onTap: () {}),
            ],
          ),
        ),
      ),
    );
    expect(find.text('8:26 PM'), findsNWidgets(2));
    expect(find.textContaining('2026'), findsNothing);
    expect(find.byKey(const Key('notification_unread_dot')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
