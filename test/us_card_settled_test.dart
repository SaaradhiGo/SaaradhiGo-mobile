// US card trips (QA trip TV-261211-YCPG, 11 Dec): paid by the card held at
// booking, but the completion screen said "PAID BY CASH" and "Cash payment
// received". The trip record decides card vs cash, never the polling order.
import 'package:flutter_test/flutter_test.dart';
import 'package:saaradhigo_rider/l10n/app_localizations_en.dart';
import 'package:saaradhigo_rider/state/ride_notifier.dart';
import 'package:saaradhigo_rider/ui/appearance_settings.dart';
import 'package:saaradhigo_rider/ui/trip_widgets.dart';

void main() {
  group('paidByCardOnServer', () {
    test('a settled US card trip is a card payment', () {
      final trip = {
        'status': 'completed',
        'payment_status': 'completed',
        'payment_method': 'card',
        'currency': 'USD',
      };
      expect(isSettledCompletedTrip(trip), isTrue);
      expect(paidByCardOnServer(trip), isTrue);
    });

    test('a card hold counts even without the method', () {
      expect(paidByCardOnServer({'card_held': true}), isTrue);
      // The shape api.qa actually sends for TV-261211-YCPG.
      expect(
        paidByCardOnServer({
          'card_held': {'status': 'captured'},
        }),
        isTrue,
      );
    });

    test('the trip method wins over a leftover hold', () {
      // A US rider who switched to cash keeps a released hold: cash.
      expect(
        paidByCardOnServer({
          'payment_method': 'cash',
          'card_held': {'status': 'released'},
        }),
        isFalse,
      );
      expect(
        paidByCardOnServer({
          'card_held': {'status': 'released'},
        }),
        isFalse,
      );
      expect(
        paidByCardOnServer({
          'card_held': {'status': 'authorised'},
        }),
        isTrue,
      );
    });

    test('an India card trip is paid online at the end, not card-held', () {
      // QA, 17 Dec: "Paid by Card" with no checkout ever shown.
      for (final currency in ['INR', null]) {
        expect(
          paidByCardOnServer({
            'status': 'completed',
            'payment_status': 'pending',
            'payment_method': 'card',
            'currency': currency,
          }),
          isFalse,
          reason: '$currency',
        );
      }
      // A live hold still counts, whatever the market.
      expect(
        paidByCardOnServer({
          'payment_method': 'card',
          'currency': 'INR',
          'card_held': {'status': 'authorised'},
        }),
        isTrue,
      );
    });

    test('the online label is what the server says the rider paid with', () {
      expect(paidOnlineMethod({'paid_with': 'card'}), 'card');
      expect(paidOnlineMethod({'paid_with': 'UPI'}), 'upi');
      expect(paidOnlineMethod({'paid_with': 'netbanking'}), 'netbanking');
      // A gateway wallet is not the SaaradhiGo wallet; unknown is "online".
      for (final m in ['wallet', 'emi', '', null]) {
        expect(paidOnlineMethod({'paid_with': m}), 'online', reason: '$m');
      }
      expect(paidOnlineMethod(null), 'online');
      expect(
        paidLabelFor(paidOnlineMethod({'paid_with': 'card'})),
        'PAID BY CARD',
      );
      expect(paidLabelFor(paidOnlineMethod({})), 'PAID ONLINE');
    });

    test('cash, wallet and India online are not card-held', () {
      for (final m in ['cash', 'wallet', 'upi_card', 'online', '', null]) {
        expect(
          paidByCardOnServer({'payment_method': m}),
          isFalse,
          reason: '$m',
        );
      }
      expect(paidByCardOnServer(null), isFalse);
    });
  });

  group('payment method label', () {
    final l = AppLocalizationsEn();

    test('a card reads Card, never UPI', () {
      expect(paymentMethodLabel(l, 'card'), 'Card');
      expect(paymentMethodLabel(l, 'card'), isNot(contains('UPI')));
    });

    test('India online keeps its UPI / card words', () {
      expect(paymentMethodLabel(l, 'upi_card'), l.payOnline);
      expect(paymentMethodLabel(l, 'cash'), l.payCash);
    });
  });
}
