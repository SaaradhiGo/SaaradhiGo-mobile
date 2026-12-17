// 17 Dec (owner): an unpaid online ride blocks booking until paid. The
// refusal shows the reason and one "Pay ₹X now" (checkout in India, the saved
// card in the US); once paid, "Book now" sends the same ride again.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:saaradhigo_rider/core/market/booking_refusal.dart';
import 'package:saaradhigo_rider/providers/map_provider.dart';
import 'package:saaradhigo_rider/screens/components/market_overlays.dart';
import 'package:saaradhigo_rider/services/card_hold_service.dart';
import 'package:saaradhigo_rider/services/online_payment.dart';
import 'package:saaradhigo_rider/services/unpaid_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _indiaFrame = <String, dynamic>{
  'type': 'error',
  'code': 'UNPAID_LAST_TRIP',
  'message': 'Pay for your last trip',
  'trip_id': 1426,
  'amount': '343.00',
  'currency': 'INR',
  'pay_by': 'checkout',
  'can_retry_card': false,
  'trip_ids': [1426],
};

const _usDetails = <String, dynamic>{
  'trip_id': 77,
  'amount': '18.40',
  'currency': 'USD',
  'pay_by': 'card',
  'can_retry_card': true,
};

class _Draft extends MapProvider {
  _Draft({required this.ready, this.holdProblem});
  final bool ready;
  final String? holdProblem;
  int holds = 0;

  @override
  bool get canRebook => ready;

  @override
  Future<String?> holdCardIfNeeded({CardHoldService? service}) async {
    holds++;
    return holdProblem;
  }
}

Widget _card(
  BookingRefusal refusal, {
  Future<OnlinePaymentResult> Function(int)? onPayTrip,
  Future<UnpaidPayResult> Function()? onPay,
  Future<void> Function()? onRebook,
  VoidCallback? onDismiss,
  VoidCallback? onHelp,
}) => MaterialApp(
  home: Scaffold(
    body: BookingRefusalCard(
      refusal: refusal,
      onPayTrip: onPayTrip,
      onPay: onPay,
      onRebook: onRebook,
      onDismiss: onDismiss,
      onHelp: onHelp,
    ),
  ),
);

void main() {
  group('the refusal names the trip and the amount', () {
    test('India: checkout for the trip, "Pay ₹343 now"', () {
      final r = unpaidRefusal(_indiaFrame);
      expect(r.code, kUnpaidLastTrip);
      expect(r.message, 'Pay for your last trip');
      expect(r.payTripId, 1426);
      expect(r.canPayByCheckout, isTrue);
      expect(r.canPay, isFalse);
      expect(r.payLabel, 'Pay ₹343 now');
    });

    test('US: the saved card, "Pay \$18.40 now"', () {
      final r = unpaidRefusal(_usDetails, message: 'Pay for your last trip');
      expect(r.payByCard, isTrue);
      expect(r.canPayByCheckout, isFalse);
      expect(r.canPay, isTrue);
      expect(r.payLabel, r'Pay $18.40 now');
    });

    test('an older server (no amount) still offers "Pay now"', () {
      final r = unpaidRefusal({'can_retry_card': true});
      expect(r.payByCard, isTrue);
      expect(r.payLabel, 'Pay now');
      expect(r.message, kUnpaidFallbackMessage);
    });

    test('the US card hold 409 carries the trip under error.unpaid', () async {
      SharedPreferences.setMockInitialValues({});
      BookingRefusalState.instance.dismiss();
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {
              'code': 'UNPAID_LAST_TRIP',
              'message': 'Pay for your last trip',
              'unpaid': _usDetails,
            },
          }),
          409,
        ),
      );
      final out = await CardHoldService(
        client: client,
        present: (_) async => true,
      ).hold('q1');
      expect(out.ok, isFalse);
      final shown = BookingRefusalState.instance.latest!;
      expect(shown.payTripId, 77);
      expect(shown.payLabel, r'Pay $18.40 now');
      BookingRefusalState.instance.dismiss();
    });
  });

  group('India: Pay ₹X now opens checkout, then Book now', () {
    testWidgets('paid: the rider books the same ride with one tap', (t) async {
      final paidFor = <int>[];
      var rebooked = 0;
      var dismissed = 0;
      await t.pumpWidget(
        _card(
          unpaidRefusal(_indiaFrame),
          onPayTrip: (id) async {
            paidFor.add(id);
            return const OnlinePaymentResult(OnlinePaymentOutcome.paid);
          },
          onRebook: () async => rebooked++,
          onDismiss: () => dismissed++,
        ),
      );
      expect(find.text('Pay for your last trip'), findsOneWidget);
      expect(find.text('Pay ₹343 now'), findsOneWidget);
      expect(find.byKey(const Key('unpaid_rebook_button')), findsNothing);

      await t.tap(find.byKey(const Key('unpaid_pay_button')));
      await t.pump();
      expect(paidFor, [1426]);
      expect(find.text(kUnpaidPaidMessage), findsOneWidget);

      await t.tap(find.byKey(const Key('unpaid_rebook_button')));
      await t.pump();
      expect(rebooked, 1);
      expect(dismissed, 1);
    });

    testWidgets('cancelled: says so, offers Pay again, no Book now', (t) async {
      await t.pumpWidget(
        _card(
          unpaidRefusal(_indiaFrame),
          onPayTrip: (_) async =>
              const OnlinePaymentResult(OnlinePaymentOutcome.cancelled),
          onRebook: () async {},
        ),
      );
      await t.tap(find.byKey(const Key('unpaid_pay_button')));
      await t.pump();
      expect(find.text('Payment cancelled.'), findsOneWidget);
      expect(find.byKey(const Key('unpaid_pay_button')), findsOneWidget);
      expect(find.byKey(const Key('unpaid_rebook_button')), findsNothing);
    });

    testWidgets('nothing owed after all (a promo) also lets the rider book', (
      t,
    ) async {
      await t.pumpWidget(
        _card(
          unpaidRefusal(_indiaFrame),
          onPayTrip: (_) async =>
              const OnlinePaymentResult(OnlinePaymentOutcome.notCharged),
          onRebook: () async {},
        ),
      );
      await t.tap(find.byKey(const Key('unpaid_pay_button')));
      await t.pump();
      expect(find.byKey(const Key('unpaid_rebook_button')), findsOneWidget);
    });
  });

  testWidgets('US: Pay \$X now charges the saved card, then Book now', (
    t,
  ) async {
    var charged = 0;
    var rebooked = 0;
    await t.pumpWidget(
      _card(
        unpaidRefusal(_usDetails, message: 'Pay for your last trip'),
        onPay: () async {
          charged++;
          return const UnpaidPayResult(paid: true, message: kUnpaidPaidMessage);
        },
        onRebook: () async => rebooked++,
      ),
    );
    expect(find.text(r'Pay $18.40 now'), findsOneWidget);
    await t.tap(find.byKey(const Key('unpaid_pay_button')));
    await t.pump();
    await t.tap(find.byKey(const Key('unpaid_rebook_button')));
    await t.pump();
    expect((charged, rebooked), (1, 1));
  });

  group('Book now sends the same ride again', () {
    test('with the draft: holds the card if needed, then searches', () async {
      final pushed = <String>[];
      final mp = _Draft(ready: true);
      expect(await rebookAfterPaying(mp, pushed.add), isNull);
      expect(mp.holds, 1);
      expect(pushed, ['/searching-driver']);
    });

    test('a card hold problem is said and nothing is booked', () async {
      final pushed = <String>[];
      final mp = _Draft(ready: true, holdProblem: 'Card declined.');
      expect(await rebookAfterPaying(mp, pushed.add), 'Card declined.');
      expect(pushed, isEmpty);
    });

    test('no ride left to send: the rider chooses again', () async {
      final pushed = <String>[];
      expect(
        await rebookAfterPaying(_Draft(ready: false), pushed.add),
        'Paid. Choose your ride again to book.',
      );
      expect(pushed, isEmpty);
    });
  });

  testWidgets(
    'several unpaid rides: the total, each paid in turn, then Book now',
    (t) async {
      final paidFor = <int>[];
      var rebooked = 0;
      await t.pumpWidget(
        _card(
          unpaidRefusal({
            ..._indiaFrame,
            'trip_ids': [1426, 1300],
            'total_amount': '463.00',
            'trips': [
              {'trip_id': 1426, 'amount': '343.00', 'currency': 'INR'},
              {'trip_id': 1300, 'amount': '120.00', 'currency': 'INR'},
            ],
          }),
          onPayTrip: (id) async {
            paidFor.add(id);
            return const OnlinePaymentResult(OnlinePaymentOutcome.paid);
          },
          onRebook: () async => rebooked++,
        ),
      );
      expect(find.text('2 unpaid rides, ₹463 in total.'), findsOneWidget);
      expect(find.text('Pay ₹343 now'), findsOneWidget);
      await t.tap(find.byKey(const Key('unpaid_pay_button')));
      await t.pump();
      expect(find.text('Paid. 1 more to pay.'), findsOneWidget);
      expect(find.text('Pay ₹120 now'), findsOneWidget);
      expect(find.byKey(const Key('unpaid_rebook_button')), findsNothing);
      await t.tap(find.byKey(const Key('unpaid_pay_button')));
      await t.pump();
      expect(paidFor, [1426, 1300]);
      await t.tap(find.byKey(const Key('unpaid_rebook_button')));
      await t.pump();
      expect(rebooked, 1);
    },
  );

  testWidgets('payment not confirmable: no Pay, Help instead', (t) async {
    var help = 0;
    await t.pumpWidget(
      _card(
        unpaidRefusal({
          ..._indiaFrame,
          'message':
              "We can't confirm your payment yet. Try again in a few minutes.",
          'confirming': true,
          'help': true,
        }),
        onPayTrip: (_) async => throw StateError('must not pay'),
        onHelp: () => help++,
      ),
    );
    expect(find.textContaining("can't confirm"), findsOneWidget);
    expect(find.byKey(const Key('unpaid_pay_button')), findsNothing);
    await t.tap(find.byKey(const Key('unpaid_help_button')));
    expect(help, 1);
  });

  test('US Pay now names the trip it pays', () async {
    SharedPreferences.setMockInitialValues({});
    Object? sent;
    final client = MockClient((r) async {
      sent = jsonDecode(r.body);
      return http.Response(
        jsonEncode({
          'data': {'result': 'paid', 'trip_id': 77},
        }),
        200,
      );
    });
    final out = await UnpaidTripService(client: client).pay(tripId: 77);
    expect(out.paid, isTrue);
    expect(sent, {'trip_id': 77});
  });

  testWidgets('US: nothing_to_pay counts as paid, so Book now is offered', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'data': {'unpaid': null, 'result': 'nothing_to_pay'},
        }),
        200,
      ),
    );
    final out = await UnpaidTripService(client: client).pay(tripId: 77);
    expect(out.paid, isTrue);
    var rebooked = 0;
    await t.pumpWidget(
      _card(
        unpaidRefusal(_usDetails, message: 'Pay for your last trip'),
        onPay: () async => out,
        onRebook: () async => rebooked++,
      ),
    );
    await t.tap(find.byKey(const Key('unpaid_pay_button')));
    await t.pump();
    await t.tap(find.byKey(const Key('unpaid_rebook_button')));
    await t.pump();
    expect(rebooked, 1);
  });
}
