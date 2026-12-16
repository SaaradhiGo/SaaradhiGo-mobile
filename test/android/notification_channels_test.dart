import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The channels are created natively (NotificationChannels.kt). This guards the
// contract the backend relies on: exact ids, a localised name for each, and a
// manifest default so unmarked pushes stop landing in "Miscellaneous".
void main() {
  const main = 'android/app/src/main';

  test('Kotlin creates exactly rides, safety and payments', () {
    final src = File(
      Directory('$main/kotlin')
          .listSync(recursive: true)
          .whereType<File>()
          .firstWhere((f) => f.path.endsWith('NotificationChannels.kt'))
          .path,
    ).readAsStringSync();
    final ids = RegExp(
      r'NotificationChannel\(\s*"(\w+)"',
    ).allMatches(src).map((m) => m.group(1)).toList();
    expect(ids, ['rides', 'safety', 'payments']);
  });

  test('MainActivity creates the channels at start', () {
    final src = Directory('$main/kotlin')
        .listSync(recursive: true)
        .whereType<File>()
        .firstWhere((f) => f.path.endsWith('MainActivity.kt'))
        .readAsStringSync();
    expect(src, contains('NotificationChannels.create(this)'));
  });

  test('manifest defaults pushes to the rides channel', () {
    final xml = File('$main/AndroidManifest.xml').readAsStringSync();
    expect(
      xml,
      matches(
        RegExp(r'default_notification_channel_id"\s+android:value="rides"'),
      ),
    );
  });

  for (final dir in ['values', 'values-hi', 'values-te']) {
    test('$dir has a name for every channel', () {
      final xml = File(
        '$main/res/$dir/notification_channels.xml',
      ).readAsStringSync();
      for (final key in [
        'channel_rides',
        'channel_safety',
        'channel_payments',
      ]) {
        expect(xml, matches(RegExp('name="$key">[^<]+<')));
      }
    });
  }
}
