// Round 21 (owner): one notification per event, and no chat banner over a
// chat opened from its push.
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/navigation/chat_presence.dart';
import 'package:saaradhigo_rider/navigation/notification_routes.dart';
import 'package:saaradhigo_rider/services/ride_foreground_link.dart';
import 'package:saaradhigo_rider/state/ride_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(ChatPresence.reset);

  group('2: the ongoing-ride notification never repeats an event', () {
    test('searching says so (no push for it)', () {
      expect(
        rideNotificationTitle(RideStatus.searchingDriver),
        'Searching for a driver…',
      );
    });

    test('accepted, arrived and started read the same neutral line', () {
      for (final s in [
        RideStatus.driverAccepted,
        RideStatus.driverArrived,
        RideStatus.rideStarted,
      ]) {
        expect(rideNotificationTitle(s), 'Your ride');
        final text = rideNotificationContent(
          RideState(status: s, destinationAddress: 'Airport'),
        );
        expect(text, 'To Airport');
      }
    });
  });

  group('3: a chat opened from its push gets no banner', () {
    test('the push tap claims the notice before the chat opens', () {
      openPushedNotification({'event': kChatMessageEvent, 'trip_id': '41'});
      expect(ChatPresence.claimNotice(41), isFalse);
      expect(ChatPresence.recentlyAnnounced(41), isTrue);
    });

    test('another trip is still announced', () {
      ChatPresence.opening(41);
      expect(ChatPresence.claimNotice(42), isTrue);
    });

    test('the claim lapses after a while', () {
      final t = DateTime(2027, 1, 2, 10);
      ChatPresence.opening(41, now: t);
      expect(
        ChatPresence.claimNotice(41, now: t.add(const Duration(seconds: 30))),
        isTrue,
      );
    });
  });
}
