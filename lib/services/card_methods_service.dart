import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_config.dart';
import '../l10n/current_strings.dart';
import 'card_hold_service.dart'
    show holdSheetApplePay, kStripeMerchantIdentifier, sgPaymentSheetAppearance;

/// A card the rider saved with Stripe (USA). Only brand, last four and expiry
/// ever reach the app.
class SavedCard {
  const SavedCard({
    required this.id,
    required this.brand,
    required this.last4,
    required this.expMonth,
    required this.expYear,
    required this.isDefault,
  });

  final int id;
  final String brand;
  final String last4;
  final int expMonth;
  final int expYear;
  final bool isDefault;

  static SavedCard? fromJson(Object? json) {
    if (json is! Map) return null;
    final data = json['data'] is Map ? json['data'] as Map : json;
    final id = int.tryParse('${data['id'] ?? ''}');
    if (id == null) return null;
    return SavedCard(
      id: id,
      brand: data['brand']?.toString() ?? '',
      last4: data['last4']?.toString() ?? '',
      expMonth: int.tryParse('${data['exp_month'] ?? ''}') ?? 0,
      expYear: int.tryParse('${data['exp_year'] ?? ''}') ?? 0,
      isDefault: data['is_default'] == true,
    );
  }
}

/// A card brand as Stripe sends it ("visa", "amex") in the words riders know:
/// "Visa", "American Express".
String cardBrandLabel(String raw) {
  final key = raw.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
  const known = {
    'visa': 'Visa',
    'mastercard': 'Mastercard',
    'amex': 'American Express',
    'americanexpress': 'American Express',
    'discover': 'Discover',
    'diners': 'Diners Club',
    'dinersclub': 'Diners Club',
    'jcb': 'JCB',
    'unionpay': 'UnionPay',
  };
  final name = known[key];
  if (name != null) return name;
  final words = raw
      .trim()
      .split(RegExp(r'[\s_-]+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase());
  final text = words.join(' ');
  return text.isEmpty ? 'Card' : text;
}

/// A started card save: the SetupIntent Stripe's sheet confirms.
class CardSetup {
  const CardSetup({
    required this.setupIntentId,
    required this.clientSecret,
    required this.customerId,
    required this.publishableKey,
    required this.testMode,
  });

  final String setupIntentId;
  final String clientSecret;
  final String customerId;
  final String publishableKey;
  final bool testMode;
}

/// What a call came to: the result, or the server's own message. [missing] is
/// an older backend without the saved-card endpoints (404).
class CardCall<T> {
  const CardCall.ok(this.value) : message = null, missing = false;
  const CardCall.failed(this.message) : value = null, missing = false;
  const CardCall.missing() : value = null, message = null, missing = true;
  const CardCall.cancelled() : value = null, message = '', missing = false;

  final T? value;
  final String? message;
  final bool missing;
  bool get ok => value != null;
}

/// Shows Stripe's payment sheet in setup mode; replaced in tests. True when
/// the rider saved the card, false when they closed the sheet.
typedef PresentSetupSheet = Future<bool> Function(CardSetup setup);

Future<bool> presentStripeSetupSheet(CardSetup setup) async {
  Stripe.publishableKey = setup.publishableKey;
  final applePay = holdSheetApplePay(
    isIOS: defaultTargetPlatform == TargetPlatform.iOS,
  );
  if (applePay != null) {
    Stripe.merchantIdentifier = kStripeMerchantIdentifier;
  }
  await Stripe.instance.applySettings();
  await Stripe.instance.initPaymentSheet(
    paymentSheetParameters: SetupPaymentSheetParameters(
      setupIntentClientSecret: setup.clientSecret,
      merchantDisplayName: 'SaaradhiGo',
      primaryButtonLabel: sgStringsNow().cardSetupButton,
      googlePay: const PaymentSheetGooglePay(merchantCountryCode: 'US'),
      applePay: applePay,
      appearance: sgPaymentSheetAppearance(),
    ),
  );
  try {
    await Stripe.instance.presentPaymentSheet();
    return true;
  } on StripeException catch (e) {
    if (e.error.code == FailureCode.Canceled) return false;
    rethrow;
  }
}

class CardMethodsService {
  CardMethodsService({http.Client? client, PresentSetupSheet? present})
    : _client = client,
      _present = present ?? presentStripeSetupSheet;

  final http.Client? _client;
  final PresentSetupSheet _present;

  static String get _notAvailable => sgStringsNow().msgCardUnavailable;

  Future<Map<String, String>> _headers() async {
    final token = (await SharedPreferences.getInstance()).getString(
      'access_token',
    );
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Uri _uri(String path) =>
      Uri.parse('${AppConfig.baseUrl}/payments/card/$path');

  static Object? _decode(http.Response r) =>
      r.body.isEmpty ? null : jsonDecode(r.body);

  static Map? _data(Object? body) =>
      body is Map ? (body['data'] is Map ? body['data'] as Map : body) : null;

  static String? _errorMessage(Object? body) {
    final err = body is Map ? body['error'] : null;
    return err is Map ? err['message']?.toString() : null;
  }

  Future<CardCall<T>> _guard<T>(
    Future<CardCall<T>> Function(http.Client client) body,
  ) async {
    final client = _client ?? http.Client();
    try {
      return await body(client);
    } on StripeException catch (e) {
      debugPrint('Card setup: Stripe sheet error ${e.error.code}');
      return CardCall.failed(e.error.localizedMessage ?? _notAvailable);
    } catch (e) {
      debugPrint('Saved card call failed: $e');
      return CardCall.failed(_notAvailable);
    } finally {
      if (_client == null) client.close();
    }
  }

  /// The saved cards, the default first.
  Future<CardCall<List<SavedCard>>> list() => _guard((client) async {
    final r = await client
        .get(_uri('methods/'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    if (r.statusCode == 404) return const CardCall.missing();
    final body = _decode(r);
    if (r.statusCode >= 300) {
      return CardCall.failed(_errorMessage(body) ?? _notAvailable);
    }
    final raw = _data(body)?['cards'];
    final cards = <SavedCard>[
      if (raw is List)
        for (final c in raw)
          if (SavedCard.fromJson(c) != null) SavedCard.fromJson(c)!,
    ];
    return CardCall.ok(cards);
  });

  Future<CardCall<SavedCard>> setDefault(int id) => _guard((client) async {
    final r = await client
        .post(_uri('methods/$id/default/'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final body = _decode(r);
    if (r.statusCode >= 300) {
      return CardCall.failed(_errorMessage(body) ?? _notAvailable);
    }
    final card = SavedCard.fromJson(body);
    return card == null ? CardCall.failed(_notAvailable) : CardCall.ok(card);
  });

  /// Removes a card; the server's message (CARD_IN_USE) comes back as it is.
  Future<CardCall<bool>> remove(int id) => _guard((client) async {
    final r = await client
        .delete(_uri('methods/$id/'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    if (r.statusCode >= 300) {
      return CardCall.failed(_errorMessage(_decode(r)) ?? _notAvailable);
    }
    return const CardCall.ok(true);
  });

  /// Saves a new card: start a SetupIntent, let the rider confirm it in
  /// Stripe's sheet (skipped in test mode), then confirm it on the backend.
  Future<CardCall<SavedCard>> addCard() => _guard((client) async {
    final r = await client
        .post(_uri('setup/'), headers: await _headers(), body: '{}')
        .timeout(const Duration(seconds: 20));
    if (r.statusCode == 404) return const CardCall.missing();
    final body = _decode(r);
    if (r.statusCode >= 300) {
      return CardCall.failed(_errorMessage(body) ?? _notAvailable);
    }
    final d = _data(body);
    final intentId = d?['setup_intent_id']?.toString() ?? '';
    if (intentId.isEmpty) return CardCall.failed(_notAvailable);
    final setup = CardSetup(
      setupIntentId: intentId,
      clientSecret: d?['client_secret']?.toString() ?? '',
      customerId: d?['customer_id']?.toString() ?? '',
      publishableKey: d?['publishable_key']?.toString() ?? '',
      testMode: d?['test_mode'] == true,
    );
    // QA fake: no client secret, nothing for Stripe to show.
    final skipSheet = setup.testMode || setup.clientSecret.isEmpty;
    if (!skipSheet) {
      if (setup.publishableKey.isEmpty) return CardCall.failed(_notAvailable);
      if (!await _present(setup)) return const CardCall.cancelled();
    }
    final c = await client
        .post(
          _uri('setup/confirm/'),
          headers: await _headers(),
          body: jsonEncode({'setup_intent_id': intentId}),
        )
        .timeout(const Duration(seconds: 20));
    final confirmed = _decode(c);
    if (c.statusCode >= 300) {
      return CardCall.failed(_errorMessage(confirmed) ?? _notAvailable);
    }
    final card = SavedCard.fromJson(confirmed);
    return card == null ? CardCall.failed(_notAvailable) : CardCall.ok(card);
  });
}
