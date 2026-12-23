// US card setup (22 Dec, owner): a rider pays nothing before a driver accepts.
// No saved card: Stripe's setup sheet, then the backend confirms, then the
// booking goes on with no card_hold_id. A saved card: straight on.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:saaradhigo_rider/core/market/market_config.dart';
import 'package:saaradhigo_rider/core/market/market_config_store.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:saaradhigo_rider/providers/map_provider.dart';
import 'package:saaradhigo_rider/providers/wallet_provider.dart';
import 'package:saaradhigo_rider/screens/profile/manage_payment_methods_screen.dart';
import 'package:saaradhigo_rider/services/card_hold_service.dart';
import 'package:saaradhigo_rider/services/card_methods_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _card(int id, {bool def = false}) => {
  'id': id,
  'brand': 'Visa',
  'last4': '4242',
  'exp_month': 3,
  'exp_year': 2030,
  'is_default': def,
};

class _Api {
  _Api({this.cards = const [], this.setup404 = false, this.testMode = true});
  List<Map<String, dynamic>> cards;
  final bool setup404;
  final bool testMode;
  final calls = <String>[];
  Map<String, dynamic>? removeError;

  http.Client client() => MockClient((r) async {
    final key = '${r.method} ${r.url.path.split('/payments/card/').last}';
    calls.add(key);
    Map<String, dynamic> ok(Object data, [int code = 200]) => {
      'code': code,
      'data': data,
    };
    http.Response res(Object body, int code) =>
        http.Response(jsonEncode(body), code);
    if (key == 'GET methods/') return res(ok({'cards': cards}), 200);
    if (key == 'POST setup/') {
      if (setup404) return res({}, 404);
      return res(
        ok({
          'setup_intent_id': 'seti_1',
          'client_secret': testMode ? '' : 'seti_1_secret',
          'customer_id': 'cus_1',
          'publishable_key': 'pk_test',
          'test_mode': testMode,
        }),
        201,
      );
    }
    if (key == 'POST setup/confirm/') {
      cards = [...cards, _card(9, def: cards.isEmpty)];
      return res(ok(_card(9, def: true)), 200);
    }
    if (key.startsWith('POST methods/') && key.endsWith('/default/')) {
      return res(ok(_card(2, def: true)), 200);
    }
    if (key.startsWith('DELETE methods/')) {
      if (removeError != null) return res({'error': removeError}, 409);
      cards = cards.where((c) => key != 'DELETE methods/${c['id']}/').toList();
      return res(ok({'removed': true}), 200);
    }
    return res({}, 500);
  });
}

class _Map extends MapProvider {
  _Map() : super();
  @override
  bool get needsCardHold => true;
  @override
  String? get selectedQuoteId => 'q1';
}

class _Hold extends CardHoldService {
  int holds = 0;
  @override
  Future<CardHoldOutcome> hold(String quoteId) async {
    holds++;
    return const CardHoldOutcome.held(7);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'access_token': 't'}));

  group('booking a US card ride', () {
    test('no saved card: setup sheet, confirm, no hold', () async {
      final api = _Api(testMode: false);
      CardSetup? shown;
      final cards = CardMethodsService(
        client: api.client(),
        present: (s) async {
          shown = s;
          return true;
        },
      );
      final hold = _Hold();
      final problem = await _Map().holdCardIfNeeded(
        service: hold,
        cards: cards,
      );
      expect(problem, isNull);
      expect(shown?.clientSecret, 'seti_1_secret');
      expect(api.calls, ['GET methods/', 'POST setup/', 'POST setup/confirm/']);
      expect(hold.holds, 0);
    });

    test('test mode skips the Stripe sheet and confirms directly', () async {
      final api = _Api();
      var sheets = 0;
      final cards = CardMethodsService(
        client: api.client(),
        present: (_) async {
          sheets++;
          return true;
        },
      );
      expect(await _Map().holdCardIfNeeded(cards: cards), isNull);
      expect(sheets, 0);
      expect(api.calls.last, 'POST setup/confirm/');
    });

    test('a closed sheet books nothing and says nothing', () async {
      final api = _Api(testMode: false);
      final cards = CardMethodsService(
        client: api.client(),
        present: (_) async => false,
      );
      expect(await _Map().holdCardIfNeeded(cards: cards), '');
      expect(api.calls, ['GET methods/', 'POST setup/']);
    });

    test('a saved card books directly, no sheet', () async {
      final api = _Api(cards: [_card(2, def: true)]);
      var sheets = 0;
      final cards = CardMethodsService(
        client: api.client(),
        present: (_) async {
          sheets++;
          return true;
        },
      );
      final hold = _Hold();
      expect(
        await _Map().holdCardIfNeeded(service: hold, cards: cards),
        isNull,
      );
      expect(sheets, 0);
      expect(api.calls, ['GET methods/']);
      expect(hold.holds, 0);
    });

    test('an older backend (404 on setup) falls back to the hold', () async {
      final api = _Api(setup404: true);
      final hold = _Hold();
      final cards = CardMethodsService(client: api.client());
      expect(
        await _Map().holdCardIfNeeded(service: hold, cards: cards),
        isNull,
      );
      expect(hold.holds, 1);
    });
  });

  group('payment methods screen', () {
    Future<void> pump(WidgetTester t, _Api api, {String country = 'US'}) async {
      MarketConfigStore.instance.debugSet(
        MarketConfig.fromData({
          'country': {'code': country, 'name': country},
        }),
      );
      await t.pumpWidget(
        ChangeNotifierProvider<WalletProvider>(
          create: (_) => WalletProvider(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ManagePaymentMethodsScreen(
              cards: CardMethodsService(client: api.client()),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('lists cards with a Default tag; set default; add', (t) async {
      final api = _Api(cards: [_card(1, def: true), _card(2)]);
      await pump(t, api);
      expect(find.text('Visa ·· 4242'), findsNWidgets(2));
      expect(find.text('Expires 03/2030'), findsNWidgets(2));
      expect(find.byKey(const Key('pm_default_1')), findsOneWidget);
      expect(find.byKey(const Key('pm_set_default_1')), findsNothing);
      await t.tap(find.byKey(const Key('pm_set_default_2')));
      await t.pumpAndSettle();
      expect(api.calls, contains('POST methods/2/default/'));
      await t.tap(find.byKey(const Key('pm_add_card')));
      await t.pumpAndSettle();
      expect(api.calls, contains('POST setup/confirm/'));
    });

    testWidgets('remove asks first, then removes', (t) async {
      final api = _Api(cards: [_card(1, def: true), _card(2)]);
      await pump(t, api);
      await t.tap(find.byKey(const Key('pm_remove_2')));
      await t.pumpAndSettle();
      expect(find.text('Remove this card?'), findsOneWidget);
      await t.tap(find.byKey(const Key('pm_remove_no')));
      await t.pumpAndSettle();
      expect(api.calls.where((c) => c.startsWith('DELETE')), isEmpty);
      await t.tap(find.byKey(const Key('pm_remove_2')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('pm_remove_yes')));
      await t.pumpAndSettle();
      expect(api.calls, contains('DELETE methods/2/'));
      expect(find.byKey(const Key('pm_card_2')), findsNothing);
    });

    testWidgets('CARD_IN_USE shows the server message as it is', (t) async {
      const msg = 'This card is paying for a ride in progress.';
      final api = _Api(cards: [_card(1, def: true)])
        ..removeError = {'code': 'CARD_IN_USE', 'message': msg};
      await pump(t, api);
      await t.tap(find.byKey(const Key('pm_remove_1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('pm_remove_yes')));
      await t.pumpAndSettle();
      expect(find.text(msg), findsOneWidget);
      expect(find.byKey(const Key('pm_card_1')), findsOneWidget);
    });

    testWidgets('India shows no card list', (t) async {
      final api = _Api();
      await pump(t, api, country: 'IN');
      expect(api.calls, isEmpty);
      expect(find.byKey(const Key('pm_add_card')), findsNothing);
    });
  });
}
