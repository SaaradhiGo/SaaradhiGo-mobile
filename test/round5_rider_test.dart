import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:saaradhigo_rider/providers/map_provider.dart';
import 'package:saaradhigo_rider/services/chat_log.dart';
import 'package:saaradhigo_rider/services/chat_service.dart';
import 'package:saaradhigo_rider/services/fare_service.dart';
import 'package:saaradhigo_rider/services/map_service.dart';
import 'package:saaradhigo_rider/ui/chat_message_button.dart';

class _Fare extends Fake implements FareService {
  @override
  String? lastOutsideArea;
  @override
  Future<List<String>?> vehicleTypesAt(double lat, double lng) async => [
    'sedan',
  ];
  @override
  Future<Map<String, dynamic>?> estimateFare({
    required double pickupLat,
    required double pickupLng,
    required double destinationLat,
    required double destinationLng,
    required double distanceKm,
    required int durationMin,
    required String vehicleType,
  }) async => {'estimated_fare': '100.00', 'vehicle_type': vehicleType};
}

class _Loc extends Fake implements LocationService {
  bool fail = false;
  @override
  Future<Map<String, dynamic>?> getDirections({
    required LatLng origin,
    required LatLng destination,
  }) async {
    if (fail) return null;
    return {
      'distance': '5.0 km',
      'duration': '10 mins',
      'bounds': {
        'southwest': {'lat': 0.0, 'lng': 0.0},
        'northeast': {'lat': 1.0, 'lng': 1.0},
      },
      'polylineCoordinates': [origin, destination],
    };
  }

  @override
  Future<PlaceDetails?> getPlaceDetails(String id, String token) async {
    final far = id == 'far';
    return PlaceDetails(
      placeId: id,
      name: id,
      formattedAddress: id,
      latitude: far ? 17.9 : 17.45,
      longitude: far ? 78.9 : 78.40,
    );
  }
}

void main() {
  group('ChatLog: one message is one bubble', () {
    test('the server broadcast replaces the pending bubble', () {
      final log = ChatLog();
      final cid = log.newClientId();
      log.addPending(clientId: cid, body: 'Coming to gate 2', role: 'rider');
      expect(log.messages, hasLength(1));

      final changed = log.applyEvent({
        'type': 'message',
        'id': 41,
        'sender_role': 'rider',
        'body': 'Coming to gate 2',
        'client_id': cid,
      });

      expect(changed, isTrue);
      expect(log.messages, hasLength(1));
      expect(log.messages.single['id'], 41);
      expect(log.messages.single['_state'], isNull);
    });

    test(
      'a peer message without our client_id is added once, and not twice',
      () {
        final log = ChatLog();
        final ev = {
          'type': 'message',
          'id': 7,
          'body': 'hi',
          'client_id': null,
        };
        expect(log.applyEvent(ev), isTrue);
        expect(log.applyEvent(ev), isFalse);
        expect(log.messages, hasLength(1));
      },
    );

    test(
      'a driver message with a colliding client_id is added, not swallowed',
      () {
        final log = ChatLog(myRole: 'rider');
        final cid = log.newClientId();
        log.addPending(clientId: cid, body: 'mine', role: 'rider');
        log.applyEvent({
          'type': 'message',
          'id': 9,
          'sender_role': 'driver',
          'body': 'theirs',
          'client_id': cid,
        });
        expect(log.messages, hasLength(2));
        expect(log.messages.first['_state'], 'pending');
        expect(log.messages.last['body'], 'theirs');
      },
    );

    test('client ids do not repeat across logs', () {
      final ids = {for (var i = 0; i < 50; i++) ChatLog().newClientId()};
      expect(ids, hasLength(50));
    });

    test('CHAT_CLOSED marks that bubble failed', () {
      final log = ChatLog();
      final cid = log.newClientId();
      log.addPending(clientId: cid, body: 'x', role: 'rider');
      log.applyEvent({
        'type': 'error',
        'reason': 'CHAT_CLOSED',
        'client_id': cid,
      });
      expect(log.messages.single['_state'], 'failed');
      expect(log.messages.single['_reason'], 'CHAT_CLOSED');
    });

    test('client ids are unique and short', () {
      final log = ChatLog();
      final a = log.newClientId(), b = log.newClientId();
      expect(a, isNot(b));
      expect(a.length, lessThanOrEqualTo(64));
    });

    test('history keeps a still-pending bubble', () {
      final log = ChatLog();
      log.addPending(clientId: 'c1', body: 'later', role: 'rider');
      log.loadHistory([
        {'id': 1, 'body': 'old'},
      ]);
      expect(log.messages, hasLength(2));
    });
  });

  group('pending bubbles and paging', () {
    test('a pending bubble with no echo times out to failed', () {
      final log = ChatLog();
      log.addPending(clientId: 'c', body: 'x', role: 'rider');
      expect(log.expirePending(const Duration(seconds: 10)), isFalse);
      final later = DateTime.now().add(const Duration(seconds: 11));
      expect(
        log.expirePending(const Duration(seconds: 10), now: later),
        isTrue,
      );
      expect(log.messages.single['_state'], 'failed');
      expect(log.remove('c'), 'x');
      expect(log.messages, isEmpty);
    });

    test('next page address is read from the envelope', () {
      expect(
        ChatService.nextPageOf({
          'data': {'next': 'https://x/api/v1/ride/trip/1/chat/?page=2'},
        })?.queryParameters['page'],
        '2',
      );
      expect(
        ChatService.nextPageOf({
          'data': {'next': null},
        }),
        isNull,
      );
    });
  });

  group('ChatService.parseHistory', () {
    test('reads the paginated envelope data.results', () {
      final r = ChatService.parseHistory({
        'status': 'success',
        'data': {
          'count': 1,
          'results': [
            {'id': 1, 'body': 'driver says hi', 'sender_role': 'driver'},
          ],
        },
      });
      expect(r.single['body'], 'driver says hi');
    });

    test('still reads older shapes and garbage', () {
      expect(
        ChatService.parseHistory({
          'results': [
            {'id': 1},
          ],
        }),
        hasLength(1),
      );
      expect(
        ChatService.parseHistory({
          'data': [
            {'id': 1},
          ],
        }),
        hasLength(1),
      );
      expect(ChatService.parseHistory('nope'), isEmpty);
    });
  });

  group('ChatMessageButton', () {
    testWidgets('shows the unread count, clears it on open', (tester) async {
      var unread = 3;
      var opened = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatMessageButton(
              tripId: 5,
              label: 'Message',
              fetchUnread: (_) async => unread,
              onOpen: () async {
                opened++;
                unread = 0;
              },
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('unread_badge')), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.text('Message'));
      await tester.pump();
      expect(opened, 1);
      expect(find.byKey(const ValueKey('unread_badge')), findsNothing);
    });

    testWidgets('picks up a new message by polling', (tester) async {
      var unread = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatMessageButton(
              tripId: 5,
              label: 'Message',
              pollEvery: const Duration(seconds: 1),
              fetchUnread: (_) async => unread,
              onOpen: () async {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('unread_badge')), findsNothing);
      unread = 2;
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('2'), findsOneWidget);
    });
  });

  group('MapProvider route on every drop change', () {
    late _Loc loc;
    late MapProvider p;
    setUp(() async {
      loc = _Loc();
      p = MapProvider(locationService: loc, fareService: _Fare());
      // A pickup inside the service area.
      await p.setPickupLocation(
        'p',
        defaultName: 'Pickup',
        presetLocation: const LatLng(17.44, 78.38),
      );
    });

    test('a farther drop replaces the line and bumps the revision', () async {
      final before = p.routeRevision;
      await p.setDropLocation('near');
      final nearEnd = p.polylineCoordinates.last;
      await p.setDropLocation('far');
      expect(p.polylineCoordinates.last, isNot(nearEnd));
      expect(p.polylineCoordinates.last.latitude, closeTo(17.9, 1e-6));
      expect(p.routeRevision, greaterThan(before));
    });

    test(
      'a failed route never leaves the previous drop line on the map',
      () async {
        await p.setDropLocation('near');
        expect(p.polylineCoordinates, isNotEmpty);
        loc.fail = true;
        await p.setDropLocation('far');
        expect(p.polylineCoordinates, isEmpty);
      },
    );
  });
}
