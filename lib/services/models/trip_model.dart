import '../../core/market/market_dates.dart';

class Trip {
  final int id;
  final String pickupAddress;
  final String destinationAddress;
  final String status;
  final String? estimatedFare;
  final String? finalFare;

  /// Trip total plus any tip; null unless completed (older servers: absent).
  final String? totalCharged;
  final String? currency;

  /// Fee charged for a rider-cancelled trip; null when none (backend `cancellation_fee`).
  final String? cancellationFee;
  final String? timezone;
  final DateTime? createdAt;
  final String? vehicleType;
  final String? driverName;
  final Map<String, dynamic>? driver;

  final double? pickupLat;
  final double? pickupLng;
  final double? destinationLat;
  final double? destinationLng;

  Trip({
    required this.id,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.status,
    this.estimatedFare,
    this.finalFare,
    this.totalCharged,
    this.currency,
    this.cancellationFee,
    this.timezone,
    this.createdAt,
    this.vehicleType,
    this.driverName,
    this.driver,
    this.pickupLat,
    this.pickupLng,
    this.destinationLat,
    this.destinationLng,
  });

  factory Trip.fromJson(Map<String, dynamic> json) {
    // Map date: created_at or requested_at
    final dateStr = json['created_at'] ?? json['requested_at'];

    return Trip(
      id: json['id'] as int,
      pickupAddress: json['pickup_address'] as String? ?? 'Unknown Pickup',
      destinationAddress:
          json['destination_address'] as String? ?? 'Unknown Destination',
      status: json['status'] as String? ?? 'unknown',
      estimatedFare: json['estimated_fare']?.toString(),
      finalFare: json['final_fare']?.toString(),
      totalCharged: json['total_charged']?.toString(),
      currency: json['currency']?.toString(),
      cancellationFee: json['cancellation_fee']?.toString(),
      timezone: json['timezone']?.toString(),
      createdAt: dateStr != null ? DateTime.tryParse(dateStr) : null,
      vehicleType:
          json['vehicle_type'] as String? ??
          (json['vehicle_info'] is Map
              ? json['vehicle_info']['type'] as String?
              : json['vehicle_info'] as String?),
      pickupLat: double.tryParse(json['pickup_lat']?.toString() ?? ''),
      pickupLng: double.tryParse(json['pickup_long']?.toString() ?? ''),
      destinationLat: double.tryParse(
        json['destination_lat']?.toString() ?? '',
      ),
      destinationLng: double.tryParse(
        json['destination_long']?.toString() ?? '',
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pickup_address': pickupAddress,
      'destination_address': destinationAddress,
      'status': status,
      'estimated_fare': estimatedFare,
      'final_fare': finalFare,
      'total_charged': totalCharged,
      'currency': currency,
      'cancellation_fee': cancellationFee,
      'timezone': timezone,
      'created_at': createdAt?.toIso8601String(),
      'vehicle_type': vehicleType,
      'driver_name': driverName,
      'driver': driver,
    };
  }

  /// The history row's amount: the total charged (fare plus tip) for a
  /// completed trip, else the final fare, else the estimate.
  String get displayAmount =>
      (status == 'completed' ? totalCharged : null) ??
      finalFare ??
      estimatedFare ??
      '0';

  /// The zone this trip reads in: its own, else Asia/Kolkata for an INR trip,
  /// else null (the phone's).
  String? get zone => tripZoneFor(timezone: timezone, currency: currency);

  bool get isCancelled => status == 'cancelled';

  /// The fee actually charged, or null (absent, empty or zero).
  double? get chargedCancellationFee {
    final v = double.tryParse(cancellationFee ?? '');
    return v != null && v > 0 ? v : null;
  }

  MarketDates get dates =>
      MarketDates.forTrip(currency: currency, timezone: timezone);

  /// "16 Nov 2026, 9:37 PM IST" / "Nov 16, 2026, 9:37 PM MST".
  String? get createdStamp =>
      createdAt == null ? null : dates.stamp(createdAt!, zone);

  /// When the trip was booked, on the clock where it happened.
  DateTime? get localCreatedAt =>
      createdAt == null ? null : inTripZone(createdAt!, zone);
}
