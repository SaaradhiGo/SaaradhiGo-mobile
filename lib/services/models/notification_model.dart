class NotificationModel {
  final int id;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  /// Where a tap goes (round 19): the trip it is about, and what happened.
  final String? tripId;
  final String? event;
  final String? notifType;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.tripId,
    this.event,
    this.notifType,
  });

  /// The same notification, read.
  NotificationModel read() => NotificationModel(
    id: id,
    title: title,
    message: message,
    isRead: true,
    createdAt: createdAt,
    tripId: tripId,
    event: event,
    notifType: notifType,
  );

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as int,
      title: json['title'] as String? ?? 'No Title',
      message: json['message'] as String? ?? 'No Message',
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      tripId: (json['trip_id'] ?? (json['data'] as Map?)?['trip_id'])
          ?.toString(),
      event: (json['data'] as Map?)?['event']?.toString(),
      notifType: json['notif_type']?.toString(),
    );
  }
}
