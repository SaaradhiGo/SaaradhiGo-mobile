/// What a rider is told when a promo code is refused.
///
/// The codes are the backend's (`servers/ride/promos.py`,
/// `servers/promotions/rider_promos.py`): the preview endpoint answers them as
/// `error.code`, and the booking socket answers the same code in an `error`
/// frame when the code stopped applying between the preview and the booking.
/// The backend's own wording is for logs and the console; riders get one plain
/// sentence per reason, with no amounts or internal names in it.
library;

import '../../l10n/current_strings.dart';

Map<String, String> get kPromoRefusalMessages => {
  'PROMO_NOT_FOUND': sgStringsNow().promoNotFound,
  'PROMO_NOT_YET_VALID': sgStringsNow().promoNotYetValid,
  'PROMO_EXPIRED': sgStringsNow().promoExpired,
  'PROMO_WRONG_ZONE': sgStringsNow().promoWrongZone,
  'PROMO_MIN_FARE': sgStringsNow().promoMinFare,
  'PROMO_USER_LIMIT': sgStringsNow().promoUserLimit,
  'PROMO_LIMIT_REACHED': sgStringsNow().promoLimitReached,
  'PROMO_BUDGET_EXHAUSTED': sgStringsNow().promoBudgetExhausted,
  'PROMO_NEW_RIDERS_ONLY': sgStringsNow().promoNewRidersOnly,
  'PROMO_INVALID': sgStringsNow().promoInvalid,
};

bool isPromoRefusalCode(String? code) =>
    code != null && code.startsWith('PROMO_');

/// The sentence for [code]. An unknown `PROMO_*` code (a reason added on the
/// backend later) still gets a neutral sentence rather than a raw code.
String promoRefusalMessage(String? code) =>
    kPromoRefusalMessages[code] ?? kPromoRefusalMessages['PROMO_INVALID']!;

/// Booking was refused because a code that applied at the fare screen no
/// longer does: the rider is asked to check the fare again.
String promoBookingRefusalMessage(String? code) =>
    sgStringsNow().promoCheckFare(promoRefusalMessage(code));
