/// Booking for someone else (round 19): when the pickup is away from where the
/// rider is, ask who is riding.
library;

import 'package:latlong2/latlong.dart';

/// A pickup this far from the rider is "somewhere else".
const double kAskWhoRidingMetres = 150;

/// Who the ride is for when it is not the rider.
class Passenger {
  const Passenger({required this.name, required this.phone});
  final String name;

  /// E.164, e.g. +919876543210.
  final String phone;
}

/// True when [pickup] is more than [kAskWhoRidingMetres] from [rider]. False
/// while the rider's position is unknown: nothing to compare with.
bool pickupIsAway(LatLng pickup, LatLng? rider) =>
    rider != null &&
    const Distance().as(LengthUnit.Meter, pickup, rider) > kAskWhoRidingMetres;

/// The E.164 form of a mobile number typed for [countryCode] ("IN" or "US"):
/// ten digits, with or without the country's own prefix. Null when it is not
/// a valid number there.
String? passengerPhoneE164(String input, String countryCode) {
  final india = countryCode.toUpperCase() != 'US';
  final prefix = india ? '91' : '1';
  if (RegExp(r'[^0-9+\-() .]').hasMatch(input)) return null;
  var digits = input.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.startsWith('+$prefix')) {
    digits = digits.substring(prefix.length + 1);
  } else if (digits.length == 10 + prefix.length && digits.startsWith(prefix)) {
    digits = digits.substring(prefix.length);
  }
  // Indian mobiles start 6-9; US area codes 2-9.
  final ok = RegExp(india ? r'^[6-9]\d{9}$' : r'^[2-9]\d{9}$').hasMatch(digits);
  return ok ? '+$prefix$digits' : null;
}

/// The name of the person riding, when the trip was booked for someone else.
/// Trip payloads carry `passenger: {name, has_phone}` (the number is never sent
/// to an app); the app's own booking keeps `passenger_name`.
String? ridingNameOf(dynamic trip) {
  if (trip is! Map) return null;
  final passenger = trip['passenger'];
  final name =
      ((passenger is Map ? passenger['name'] : null) ?? trip['passenger_name'])
          ?.toString()
          .trim();
  return name == null || name.isEmpty ? null : name;
}
