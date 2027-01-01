/// The server's "free waiting is over" push (`type: waiting_charge_started`,
/// `trip_id`, `charging_from`). On the open trip the app says so; a tapped push
/// opens the trip like any other.
library;

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../navigation/notification_routes.dart';
import '../state/ride_state.dart';
import '../widgets/waiting_notice.dart';
import 'models/waiting_charge.dart';
import 'ride_service.dart';

const kWaitingStartedPush = 'waiting_charge_started';

/// The push carries no rate, so the trip is read for it.
Future<void> onWaitingStartedPush(
  Map<String, dynamic> data, {
  required RideState ride,
  RideService? rideService,
  BuildContext? context,
}) async {
  final tripId = data['trip_id']?.toString();
  if (tripId == null || !ride.isActiveRide || tripId != ride.tripId) return;
  final token = (await SharedPreferences.getInstance()).getString(
    'access_token',
  );
  if (token == null) return;
  final body = await (rideService ?? RideService()).getTripStatus(
    token,
    tripId,
  );
  final waiting = WaitingCharge.fromTrip(body?['data']);
  final target = context ?? rootNavigatorKey.currentContext;
  if (waiting == null || target == null || !target.mounted) return;
  announceWaitingStarted(target, tripId, waiting);
}
