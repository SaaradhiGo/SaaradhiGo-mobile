import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/ride_notifier.dart';
import '../state/ride_state.dart';
import 'ongoing_ride_notification_service.dart';
import '../l10n/current_strings.dart';

/// Makes the quiet notification match the ride once recovery has answered:
/// the ride's text, or no notification when no ride is on. Covers what the
/// listener cannot: a service Android restarted ("Connecting...") while the
/// state stayed "none".
void syncRideNotification(RideState s) {
  if (!s.isActiveRide) {
    OngoingRideNotificationService.stopService();
    return;
  }
  OngoingRideNotificationService.startService(
    title: rideNotificationTitle(s.status),
    content: rideNotificationContent(s),
  );
}

/// Wires the Riverpod RideState into the persistent foreground-service
/// notification.
///
/// India's most popular Android OEMs (Xiaomi/MIUI, Vivo, Oppo/ColorOS,
/// Realme) aggressively kill backgrounded apps. Without a running
/// foreground service the app is reaped within minutes of screen-off
/// during a live ride — the WebSocket dies, ride updates stop, the
/// driver-location dot freezes. A sticky foreground-service notification
/// is the only reliable way to stay alive on those phones.
///
/// The existing OngoingRideNotificationService had the wiring code but
/// was never started anywhere in the app. This function listens to the
/// ride state transitions and starts/updates/stops the service at the
/// right moments.
///
/// Call once from a `riverpod.Consumer` inside MaterialApp.builder; the
/// listener follows the Consumer's lifecycle and is removed when the app
/// is torn down.
void wireRideForegroundService(WidgetRef ref) {
  ref.listen<RideState>(rideNotifierProvider, (previous, next) {
    final prevStatus = previous?.status;
    final nextStatus = next.status;

    final wasActive = previous != null && previous.isActiveRide;
    final isActive = next.isActiveRide;

    if (!wasActive && isActive) {
      // Just entered an active ride: launch the sticky notification.
      OngoingRideNotificationService.startService(
        title: rideNotificationTitle(nextStatus),
        content: rideNotificationContent(next),
      );
      return;
    }

    if (wasActive && !isActive) {
      // Ride ended (completed / cancelled / payment-pending / rated /
      // back to none). Drop the sticky notification.
      OngoingRideNotificationService.stopService();
      return;
    }

    if (isActive && prevStatus != nextStatus) {
      // Still active but transitioning between sub-statuses — refresh
      // the notification text so the rider can see progress from the
      // shade without unlocking.
      OngoingRideNotificationService.updateNotification(
        title: rideNotificationTitle(nextStatus),
        content: rideNotificationContent(next),
      );
    }
  });
}

// Round 21 (owner: one notification per event). Once a driver has the ride,
// each event (accepted, arrived, started) comes as its own push; this sticky
// notification then only says a ride is on, so it never repeats the event.
// Searching has no push, so it still says so.
@visibleForTesting
String rideNotificationTitle(RideStatus status) {
  switch (status) {
    case RideStatus.searchingDriver:
      return sgStringsNow().notifSearchingTitle;
    default:
      return sgStringsNow().notifYourRide;
  }
}

@visibleForTesting
String rideNotificationContent(RideState s) {
  final dest = s.destinationAddress ?? s.dropLocation?.name;
  if (s.status == RideStatus.searchingDriver) {
    return dest != null
        ? sgStringsNow().notifFindingDriverTo(dest)
        : sgStringsNow().notifFindingDriver;
  }
  return dest != null
      ? sgStringsNow().notifRideToDest(dest)
      : sgStringsNow().notifTapOpen;
}
