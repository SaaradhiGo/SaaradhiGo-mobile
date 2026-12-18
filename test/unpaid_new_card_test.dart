// 18 Dec (owner): a US rider whose saved card was refused outright is not
// blocked for good. "Use another card" pays what the trip owes in Stripe's
// sheet (a one-off payment, never saved), then the ride can be booked again.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:saaradhigo_rider/core/market/booking_refusal.dart';
import 'package:saaradhigo_rider/l10n/app_localizations.dart';
import 'package:saaradhigo_rider/screens/components/market_overlays.dart';
import 'package:saaradhigo_rider/services/online_payment.dart';
import 'package:saaradhigo_rider/services/ride_service.dart';
import 'package:saaradhigo_rider/services/unpaid_trip_service.dart';

const _us = <String, dynamic>{
  'trip_id': 77,
  'amount': '18.40',
  'currency': 'USD',
  'pay_by': 'card',
  'can_retry_card': true,
  'new_card_needed': false,
};

const _stripeOrder = {
  'status': 'success',
  'data': {
    'gateway': 'stripe',
    'order_id': 'pi_sheet_1',
    'client_secret': 'pi_sheet_1_secret',
    'publishable_key': 'pk_test',
    'amount': '18.40',
    'currency': 'USD',
    'trip_id': 77,
  },
};

Widget _card(
  BookingRefusal refusal, {
  Future<OnlinePaymentResult> Function(int)? onPayNewCard,
  Future<UnpaidPayResult> Function()? onPay,
  Future<void> Function()? onRebook,
}) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: BookingRefusalCard(
      refusal: refusal,
      onPayNewCard: onPayNewCard,
      onPay: onPay,
      onRebook: onRebook,
    ),
  ),
);

({OnlinePaymentFlow flow, List<String> paths}) _flow(
  Future<bool> Function(StripeOrder) sheet, {
  int verifyStatus = 200,
}) {
  final paths = <String>[];
  final client = MockClient((r) async {
    paths.add(r.url.path);
    if (r.url.path.endsWith('/payments/create-order/')) {
      return http.Response(jsonEncode(_stripeOrder), 201);
    }
    if (r.url.path.endsWith('/payments/verify/')) {
      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {'status': 'completed'},
        }),
        verifyStatus,
      );
    }
    return http.Response(
      jsonEncode({
        'data': {'payment_status': 'failed'},
      }),
      200,
    );
  });
  return (
    flow: OnlinePaymentFlow(
      rides: RideService(client: client),
      razorpay: _NoRazorpay(),
      cashfree: (_) async => null,
      stripe: sheet,
      pollInterval: Duration.zero,
      maxPolls: 1,
    ),
    paths: paths,
  );
}

class _NoRazorpay implements RazorpayLauncher {
  @override
  Future<CheckoutResult> open(RazorpayOrder order) =>
      throw StateError('Razorpay must not open in the US');
}

void main() {
  test('create-order for a US trip reads as a Stripe sheet order', () {
    final order = parseCreateOrder(Map<String, dynamic>.from(_stripeOrder));
    expect(order, isA<StripeOrder>());
    order as StripeOrder;
    expect(order.orderId, 'pi_sheet_1');
    expect(order.clientSecret, 'pi_sheet_1_secret');
    expect(order.publishableKey, 'pk_test');
  });

  test(
    'the sheet confirms the new card, then the server verifies it',
    () async {
      StripeOrder? shown;
      final f = _flow((o) async {
        shown = o;
        return true;
      });
      final r = await f.flow.pay(token: 't', tripId: 77);
      expect(r.outcome, OnlinePaymentOutcome.paid);
      expect(shown?.clientSecret, 'pi_sheet_1_secret');
      expect(
        f.paths.where((p) => p.endsWith('/payments/verify/')),
        hasLength(1),
      );
    },
  );

  test('closing the sheet pays nothing and verifies nothing', () async {
    final f = _flow((_) async => false);
    final r = await f.flow.pay(token: 't', tripId: 77);
    expect(r.outcome, OnlinePaymentOutcome.cancelled);
    expect(f.paths.where((p) => p.endsWith('/payments/verify/')), isEmpty);
  });

  test('a declined new card says so', () async {
    final f = _flow((_) async => throw Exception('card_declined'));
    final r = await f.flow.pay(token: 't', tripId: 77);
    expect(r.outcome, OnlinePaymentOutcome.failed);
    expect(r.message, contains('declined'));
  });

  testWidgets('after a hard decline: only "Use another card", then Book now', (
    t,
  ) async {
    final paid = <int>[];
    var rebooked = 0;
    await t.pumpWidget(
      _card(
        unpaidRefusal({
          ..._us,
          'can_retry_card': false,
          'new_card_needed': true,
        }, message: 'Pay for your last trip'),
        onPay: () async =>
            throw StateError('the refused card is never charged'),
        onPayNewCard: (id) async {
          paid.add(id);
          return const OnlinePaymentResult(OnlinePaymentOutcome.paid);
        },
        onRebook: () async => rebooked++,
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('unpaid_pay_button')), findsNothing);
    expect(
      find.text("Your saved card can't be used. Pay with another card."),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('unpaid_new_card_button')));
    await t.pumpAndSettle();
    expect(paid, [77]);
    await t.tap(find.byKey(const Key('unpaid_rebook_button')));
    await t.pump();
    expect(rebooked, 1);
  });

  testWidgets('a soft decline offers the saved card and another card', (
    t,
  ) async {
    await t.pumpWidget(
      _card(unpaidRefusal(_us, message: 'Pay for your last trip')),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('unpaid_pay_button')), findsOneWidget);
    expect(find.text('Use another card'), findsOneWidget);
    expect(find.byKey(const Key('unpaid_new_card_needed')), findsNothing);
  });

  testWidgets('India never shows "Use another card"', (t) async {
    await t.pumpWidget(
      _card(
        unpaidRefusal({
          'trip_id': 1426,
          'amount': '343.00',
          'currency': 'INR',
          'pay_by': 'checkout',
          'can_retry_card': false,
        }),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('unpaid_new_card_button')), findsNothing);
  });
}
