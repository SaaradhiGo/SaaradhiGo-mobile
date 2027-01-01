/// The `waiting` block of the trip detail (`GET /ride/trip/<id>/`): the pickup
/// waiting terms locked with the fare, and what was billed. Null when the trip
/// has none, or waiting is free, so nothing about it is shown.
class WaitingCharge {
  const WaitingCharge({
    required this.perMinute,
    this.perMinuteWords,
    this.currency,
    this.chargingFrom,
    this.amount,
    this.amountWords,
  });

  final double perMinute;

  /// The server's own formatting ("₹2", "$0.40"); what the rider reads.
  final String? perMinuteWords;
  final String? amountWords;
  final String? currency;

  /// Driver arrival plus the free minutes; null until the driver arrives.
  final DateTime? chargingFrom;

  /// The billed amount, once charged.
  final double? amount;

  /// Billed and more than zero.
  double? get billed => (amount ?? 0) > 0 ? amount : null;

  static WaitingCharge? fromTrip(Object? trip) {
    final w = trip is Map ? trip['waiting'] : null;
    if (w is! Map) return null;
    final rate = double.tryParse('${w['per_minute'] ?? ''}') ?? 0;
    if (rate <= 0) return null;
    return WaitingCharge(
      perMinute: rate,
      perMinuteWords: w['per_minute_words']?.toString(),
      amountWords: w['amount_words']?.toString(),
      currency: w['currency']?.toString(),
      chargingFrom: DateTime.tryParse('${w['charging_from'] ?? ''}'),
      amount: double.tryParse('${w['amount'] ?? ''}'),
    );
  }
}
