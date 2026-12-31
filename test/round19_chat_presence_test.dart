import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:saaradhigo_rider/core/passenger.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/screens/home/trip_chat_screen.dart';
import 'package:saaradhigo_rider/services/chat_service.dart';

class _Chat extends ChatService {
  final sent = <String>[];
  final _events = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;

  @override
  Future<void> connect({required int tripId, required String token}) async =>
      _events.add({'type': 'connected'});

  @override
  Future<List<Map<String, dynamic>>> fetchHistory({
    required int tripId,
    required String token,
    int maxPages = 10,
  }) async => const [];

  @override
  void ping() => sent.add('ping');
  @override
  void away() => sent.add('away');
  @override
  void markRead() {}
  @override
  void dispose() {}
}

void main() {
  testWidgets('pings while the chat is visible, says away when it is not', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'access_token': 't'});
    final chat = _Chat();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TripChatScreen(tripId: 1, myRole: 'rider', service: () => chat),
      ),
    );
    await tester.pumpAndSettle();
    expect(chat.sent, ['ping']);
    await tester.pump(const Duration(seconds: 46));
    expect(chat.sent, ['ping', 'ping']);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(seconds: 100));
    expect(chat.sent, ['ping', 'ping', 'away']);

    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(chat.sent.last, 'ping');

    await tester.pumpWidget(const SizedBox());
    expect(chat.sent.last, 'away');
  });

  test('the riding name comes from passenger.name, never a number', () {
    expect(
      ridingNameOf({
        'passenger': {'name': 'Amma K', 'has_phone': true},
      }),
      'Amma K',
    );
    expect(ridingNameOf({'passenger_name': 'Ravi'}), 'Ravi');
    expect(ridingNameOf({'passenger': null}), isNull);
  });
}
