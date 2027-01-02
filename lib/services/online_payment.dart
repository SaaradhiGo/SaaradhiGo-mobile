/// Online payment of a finished trip, provider by provider.
///
/// The backend picks the gateway per country and says which one it picked in
/// the create-order response (`gateway`, servers/payments/views.py). The app
/// branches on that and nothing else:
///
///   `razorpay`  open Razorpay Checkout with `order_id`, `key_id`,
///               `amount_paise`, `currency` and `prefill`; on success post
///               `razorpay_order_id`, `razorpay_payment_id` and
///               `razorpay_signature` to verify.
///   `cashfree`  the existing Cashfree path, unchanged. Providers are swappable
///               by backend config, so this stays.
///   anything else, or no order at all
///               "online payment unavailable": the message the backend gave
///               (or the generic one), never a checkout.
///
/// `409 NOT_CHARGED` on create-order means the rider owes nothing (a promo
/// covered the fare, or ops ended the trip as a safety incident or platform
/// fault). It is never a failure and it never opens a checkout.
///
/// Both SDKs are behind small seams so the flow is tested without a device.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../ui/sg_tokens.dart';
import 'ride_service.dart';
import '../l10n/current_strings.dart';

/// The wording of the generic "could not start an online payment" message, as
/// the screen has always shown it.
String get kPaymentUnavailableMessage => sgStringsNow().msgPaymentUnavailable;

String get kNotChargedMessage => sgStringsNow().msgNotCharged;

// ---------------------------------------------------------------------------
// The create-order response
// ---------------------------------------------------------------------------

sealed class PaymentOrder {
  const PaymentOrder();
}

/// 409 NOT_CHARGED.
class NotChargedOrder extends PaymentOrder {
  const NotChargedOrder(this.message);
  final String message;
}

/// No usable order: a refusal, an unknown gateway, a missing field.
class UnavailableOrder extends PaymentOrder {
  const UnavailableOrder(this.message, {this.notConfigured = false});
  final String message;

  /// The market has no online payment at all (503: no gateway for the
  /// country, or a gateway that cannot settle the trip's currency):
  /// trying again will not help, so the screen offers cash where the market
  /// allows it instead of the server's raw sentence.
  final bool notConfigured;
}

/// The create-order refusals that mean "this market takes no online payment"
/// (servers/payments/views.py::create_order, both answered with 503).
const Set<String> kNotConfiguredCodes = {
  'PAYMENT_GATEWAY_ERROR',
  'CURRENCY_NOT_SUPPORTED',
};

class RazorpayOrder extends PaymentOrder {
  const RazorpayOrder({
    required this.orderId,
    required this.keyId,
    required this.amountMinor,
    required this.currency,
    required this.description,
    required this.prefill,
  });

  final String orderId;
  final String keyId;
  final int amountMinor;
  final String currency;
  final String description;

  /// Only the keys the server filled in (`name`, `contact`, `email`).
  final Map<String, String> prefill;
}

class CashfreeOrder extends PaymentOrder {
  const CashfreeOrder({
    required this.orderId,
    required this.sessionId,
    required this.description,
    required this.prefill,
  });

  final String orderId;
  final String sessionId;
  final String description;
  final Map<String, String> prefill;
}

/// US: a one-off Stripe PaymentIntent for the amount owed, paid with a card
/// the rider enters in Stripe's sheet ("Use another card", 18 Dec). The card
/// is not saved for later charges.
class StripeOrder extends PaymentOrder {
  const StripeOrder({
    required this.orderId,
    required this.clientSecret,
    required this.publishableKey,
  });

  final String orderId;
  final String clientSecret;
  final String publishableKey;
}

Map<String, dynamic>? _asMap(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;

String? _nonEmpty(Object? v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty || s == 'null') ? null : s;
}

/// The error object of a failed response, if there is one.
Map<String, dynamic>? errorOf(Map<String, dynamic>? body) =>
    _asMap(body?['error']);

/// Reads a create-order response (success body, or the decoded error body the
/// service hands back).
PaymentOrder parseCreateOrder(Map<String, dynamic>? body) {
  final err = errorOf(body);
  if (err != null) {
    final code = _nonEmpty(err['code']);
    final message = _nonEmpty(err['message']);
    if (code == 'NOT_CHARGED') {
      return NotChargedOrder(message ?? 'You were not charged for this trip.');
    }
    // 503 with one of these codes. The same code with 502 is the gateway
    // failing to create one order: a retry can work, so it is not "not
    // configured".
    final notConfigured =
        body?['http_status'] == 503 && kNotConfiguredCodes.contains(code);
    return UnavailableOrder(
      message ?? kPaymentUnavailableMessage,
      notConfigured: notConfigured,
    );
  }
  if (body == null) return UnavailableOrder(kPaymentUnavailableMessage);

  final data = _asMap(body['data']) ?? body;
  final gateway = _nonEmpty(data['gateway'])?.toLowerCase();
  final prefillRaw = _asMap(data['prefill']) ?? const <String, dynamic>{};
  final prefill = <String, String>{
    for (final k in const ['name', 'contact', 'email'])
      if (_nonEmpty(prefillRaw[k]) != null) k: _nonEmpty(prefillRaw[k])!,
  };
  final description =
      _nonEmpty(data['description']) ??
      'SaaradhiGo ride'; // the server sends the description with the trip's reference

  if (gateway == 'razorpay') {
    final orderId =
        _nonEmpty(data['order_id']) ?? _nonEmpty(data['gateway_order_id']);
    final keyId = _nonEmpty(data['key_id']);
    final amount = int.tryParse(_nonEmpty(data['amount_paise']) ?? '');
    final currency = _nonEmpty(data['currency']);
    if (orderId == null ||
        keyId == null ||
        amount == null ||
        amount <= 0 ||
        currency == null) {
      return UnavailableOrder(kPaymentUnavailableMessage);
    }
    return RazorpayOrder(
      orderId: orderId,
      keyId: keyId,
      amountMinor: amount,
      currency: currency,
      description: description,
      prefill: prefill,
    );
  }

  if (gateway == 'stripe') {
    final orderId =
        _nonEmpty(data['order_id']) ?? _nonEmpty(data['gateway_order_id']);
    final secret = _nonEmpty(data['client_secret']);
    final key = _nonEmpty(data['publishable_key']);
    if (orderId == null || secret == null || key == null) {
      return UnavailableOrder(kPaymentUnavailableMessage);
    }
    return StripeOrder(
      orderId: orderId,
      clientSecret: secret,
      publishableKey: key,
    );
  }

  // `cashfree`, or an older backend that predates the `gateway` key and sends
  // only the Cashfree session: exactly what the app has always done.
  final sessionId = _nonEmpty(data['cashfree_payment_session_id']);
  if (gateway == 'cashfree' || (gateway == null && sessionId != null)) {
    final orderId =
        _nonEmpty(data['gateway_order_id']) ?? _nonEmpty(data['id']);
    if (orderId == null) {
      return UnavailableOrder(kPaymentUnavailableMessage);
    }
    return CashfreeOrder(
      orderId: orderId,
      sessionId: sessionId ?? '',
      description: description,
      prefill: prefill,
    );
  }

  // Unknown gateway, or none, in a SUCCESS response: an order was created, so
  // this is not "no online payment here". The retry/support message, never
  // a switch to cash.
  return UnavailableOrder(kPaymentUnavailableMessage);
}

// ---------------------------------------------------------------------------
// SDK seams
// ---------------------------------------------------------------------------

sealed class CheckoutResult {
  const CheckoutResult();
}

class CheckoutSuccess extends CheckoutResult {
  const CheckoutSuccess({
    required this.orderId,
    required this.paymentId,
    required this.signature,
  });
  final String orderId;
  final String paymentId;
  final String signature;
}

class CheckoutCancelled extends CheckoutResult {
  const CheckoutCancelled();
}

class CheckoutFailed extends CheckoutResult {
  const CheckoutFailed(this.message);
  final String message;
}

abstract class RazorpayLauncher {
  Future<CheckoutResult> open(RazorpayOrder order);
}

/// The real thing: `razorpay_flutter` 1.4.7.
class RazorpaySdkLauncher implements RazorpayLauncher {
  @override
  Future<CheckoutResult> open(RazorpayOrder order) {
    final razorpay = Razorpay();
    final done = Completer<CheckoutResult>();
    void finish(CheckoutResult r) {
      if (!done.isCompleted) done.complete(r);
      razorpay.clear();
    }

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) {
      finish(
        CheckoutSuccess(
          orderId: r.orderId ?? order.orderId,
          paymentId: r.paymentId ?? '',
          signature: r.signature ?? '',
        ),
      );
    });
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      if (r.code == Razorpay.PAYMENT_CANCELLED) {
        finish(const CheckoutCancelled());
      } else {
        finish(
          CheckoutFailed(r.message ?? 'The payment could not be completed.'),
        );
      }
    });
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse r) {
      // The rider picked an external wallet app: the result still arrives as
      // success or error on this same checkout.
      debugPrint('Razorpay: external wallet ${r.walletName}');
    });

    try {
      razorpay.open(razorpayOptions(order));
    } catch (e) {
      finish(CheckoutFailed('Could not open the payment screen.'));
    }
    return done.future;
  }
}

/// The options map `Razorpay.open` takes. Public for the tests.
Map<String, dynamic> razorpayOptions(RazorpayOrder order) => {
  'key': order.keyId,
  'order_id': order.orderId,
  'amount': order.amountMinor,
  'currency': order.currency,
  'name': 'SaaradhiGo',
  'description': order.description,
  if (order.prefill.isNotEmpty)
    'prefill': {
      if (order.prefill['contact'] != null) 'contact': order.prefill['contact'],
      if (order.prefill['email'] != null) 'email': order.prefill['email'],
    },
  'theme': {'color': sgHex(SgColors.gold500)},
  // Round 22: on a phone with no UPI app Checkout showed no UPI at all, so UPI could not
  // be paid (or tested). Offer every UPI flow: the UPI ID entry, the QR and the apps,
  // first, with Razorpay's other methods after it.
  'config': {
    'display': {
      'blocks': {
        'upi': {
          'name': 'UPI',
          'instruments': [
            {
              'method': 'upi',
              'flows': ['collect', 'intent', 'qr'],
            },
          ],
        },
      },
      'sequence': ['block.upi'],
      'preferences': {'show_default_blocks': true},
    },
  },
};

/// Runs the Cashfree checkout and returns its order id on success.
typedef CashfreeStarter = Future<String?> Function(CashfreeOrder order);

/// Shows Stripe's sheet for a [StripeOrder]: true once the card is confirmed,
/// false when the rider closes it. Throws when Stripe refuses the card.
typedef StripeSheet = Future<bool> Function(StripeOrder order);

// ---------------------------------------------------------------------------
// The flow
// ---------------------------------------------------------------------------

enum OnlinePaymentOutcome {
  /// The server confirmed the payment.
  paid,

  /// 409 NOT_CHARGED: nothing is owed.
  notCharged,

  /// The rider closed Checkout.
  cancelled,

  /// Checkout or verification failed.
  failed,

  /// Paid at the gateway, not yet captured: confirmation is pending.
  confirming,

  /// The order could not be made (a refusal or a gateway error): the
  /// server's message.
  unavailable,

  /// This market takes no online payment (no gateway configured): offer cash
  /// where the market allows it.
  notConfigured,
}

class OnlinePaymentResult {
  const OnlinePaymentResult(this.outcome, [this.message]);
  final OnlinePaymentOutcome outcome;
  final String? message;
}

String get kPaymentConfirmingMessage => sgStringsNow().msgPaymentConfirming;
String get kPaymentStillConfirmingMessage =>
    sgStringsNow().msgPaymentStillConfirming;

class OnlinePaymentFlow {
  OnlinePaymentFlow({
    required this.rides,
    required this.razorpay,
    required this.cashfree,
    this.stripe,
    this.pollInterval = const Duration(seconds: 3),
    this.maxPolls = 8,
    this.onConfirming,
  });

  final RideService rides;
  final RazorpayLauncher razorpay;
  final CashfreeStarter cashfree;

  /// US "Use another card"; without it a Stripe order cannot be paid here.
  final StripeSheet? stripe;

  /// How often, and at most how many times, the trip is re-read after a
  /// `409 PAYMENT_NOT_CAPTURED`. Bounded: the screen never waits forever.
  final Duration pollInterval;
  final int maxPolls;

  /// Called once when the screen should say "Payment received, confirming...".
  final VoidCallback? onConfirming;

  Future<OnlinePaymentResult> pay({
    required String token,
    required int tripId,
  }) async {
    final body = await rides.createTripPaymentOrder(token, tripId);
    // 409 ALREADY_PAID: the trip is paid (an earlier checkout the app never
    // verified, settled by the server just now). Never a second checkout.
    final refused = errorOf(body);
    if (refused?['code']?.toString() == 'ALREADY_PAID') {
      return OnlinePaymentResult(
        OnlinePaymentOutcome.paid,
        _nonEmpty(refused?['message']),
      );
    }
    final order = parseCreateOrder(body);
    switch (order) {
      case NotChargedOrder():
        return OnlinePaymentResult(
          OnlinePaymentOutcome.notCharged,
          order.message,
        );
      case UnavailableOrder():
        return OnlinePaymentResult(
          order.notConfigured
              ? OnlinePaymentOutcome.notConfigured
              : OnlinePaymentOutcome.unavailable,
          order.message,
        );
      case RazorpayOrder():
        return _razorpay(token, tripId, order);
      case CashfreeOrder():
        return _cashfree(token, order);
      case StripeOrder():
        return _stripe(token, tripId, order);
    }
  }

  Future<OnlinePaymentResult> _stripe(
    String token,
    int tripId,
    StripeOrder order,
  ) async {
    final sheet = stripe;
    if (sheet == null) {
      return OnlinePaymentResult(
        OnlinePaymentOutcome.unavailable,
        kPaymentUnavailableMessage,
      );
    }
    final bool confirmed;
    try {
      confirmed = await sheet(order);
    } catch (e) {
      debugPrint('Stripe sheet failed: $e');
      return const OnlinePaymentResult(
        OnlinePaymentOutcome.failed,
        'Your card was declined. Nothing was charged.',
      );
    }
    if (!confirmed) {
      return OnlinePaymentResult(
        OnlinePaymentOutcome.cancelled,
        sgStringsNow().paymentCanceled,
      );
    }
    final verify = await rides.verifyTripPayment(token, order.orderId, '', '');
    if (verify != null &&
        (verify['status'] == 'success' || verify['status'] == 'paid')) {
      return const OnlinePaymentResult(OnlinePaymentOutcome.paid);
    }
    // Stripe took the card; the webhook settles it if verify did not.
    onConfirming?.call();
    return _pollUntilPaid(token, tripId);
  }

  Future<OnlinePaymentResult> _razorpay(
    String token,
    int tripId,
    RazorpayOrder order,
  ) async {
    final result = await razorpay.open(order);
    switch (result) {
      case CheckoutCancelled():
        return OnlinePaymentResult(
          OnlinePaymentOutcome.cancelled,
          sgStringsNow().paymentCanceled,
        );
      case CheckoutFailed():
        return OnlinePaymentResult(OnlinePaymentOutcome.failed, result.message);
      case CheckoutSuccess():
        final verify = await rides.verifyRazorpayPayment(
          token,
          result.orderId,
          result.paymentId,
          result.signature,
        );
        if (verify.isSuccess) {
          return const OnlinePaymentResult(OnlinePaymentOutcome.paid);
        }
        if (verify.code == 'PAYMENT_NOT_CAPTURED') {
          onConfirming?.call();
          return _pollUntilPaid(token, tripId);
        }
        // The trip was paid by another checkout first: it is paid, and the
        // server says what happens to this payment (refunded).
        if (verify.code == 'ALREADY_PAID') {
          return OnlinePaymentResult(
            OnlinePaymentOutcome.paid,
            _nonEmpty(errorOf(verify.body)?['message']),
          );
        }
        return const OnlinePaymentResult(
          OnlinePaymentOutcome.failed,
          'Payment verification failed.',
        );
    }
  }

  Future<OnlinePaymentResult> _pollUntilPaid(String token, int tripId) async {
    for (var i = 0; i < maxPolls; i++) {
      await Future<void>.delayed(pollInterval);
      final status = await rides.getTripPaymentStatus(token, tripId);
      if (status == 'completed' || status == 'paid') {
        return const OnlinePaymentResult(OnlinePaymentOutcome.paid);
      }
    }
    return OnlinePaymentResult(
      OnlinePaymentOutcome.confirming,
      kPaymentStillConfirmingMessage,
    );
  }

  Future<OnlinePaymentResult> _cashfree(
    String token,
    CashfreeOrder order,
  ) async {
    final paidOrderId = await cashfree(order);
    if (paidOrderId == null) {
      // The Cashfree callback does not tell cancel from failure; it never did.
      return const OnlinePaymentResult(OnlinePaymentOutcome.cancelled);
    }
    final verify = await rides.verifyTripPayment(token, order.orderId, '', '');
    if (verify != null &&
        (verify['status'] == 'success' || verify['status'] == 'paid')) {
      return const OnlinePaymentResult(OnlinePaymentOutcome.paid);
    }
    return const OnlinePaymentResult(
      OnlinePaymentOutcome.failed,
      'Payment verification failed.',
    );
  }
}
