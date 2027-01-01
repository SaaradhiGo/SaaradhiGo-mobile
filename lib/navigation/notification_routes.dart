/// Where a tapped notification (in the list, or a push) goes. Never a blank
/// page: anything this app does not know opens the notifications list.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/appearance_settings.dart' show sgStrings;
import '../ui/sg_banner.dart';
import 'chat_presence.dart';

const kChatMessageEvent = 'trip.chat_message';

/// The app's navigator: a push arrives with no screen of its own.
final rootNavigatorKey = GlobalKey<NavigatorState>();

String notificationLocation({String? event, String? tripId}) {
  final id = int.tryParse(tripId ?? '');
  if (id == null || id <= 0) return '/notifications';
  return event == kChatMessageEvent ? '/chat/$id' : '/trip/$id';
}

/// A push was tapped. [activeTripId] is the ride on screen now: its own events
/// stay on the ride screen.
void openPushedNotification(
  Map<String, dynamic> data, {
  String? activeTripId,
  GoRouter? router,
}) {
  final event = data['event']?.toString();
  final tripId = data['trip_id']?.toString();
  // Round 21: the chat is about to open, so its message is not announced too.
  final chatTrip = int.tryParse(tripId ?? '') ?? 0;
  if (event == kChatMessageEvent && chatTrip > 0)
    ChatPresence.opening(chatTrip);
  final context = rootNavigatorKey.currentContext;
  final go = router ?? (context == null ? null : GoRouter.of(context));
  if (go == null) return;
  if (event != kChatMessageEvent && tripId != null && tripId == activeTripId) {
    return;
  }
  go.push(notificationLocation(event: event, tripId: tripId));
}

/// "New message from your driver" with "Open", unless that chat is on screen.
void announceChatMessage(int tripId, {BuildContext? context}) {
  final ctx = context ?? rootNavigatorKey.currentContext;
  if (ctx == null || tripId <= 0 || !ChatPresence.claimNotice(tripId)) return;
  final l = sgStrings(ctx);
  final router = GoRouter.maybeOf(ctx);
  showSgBanner(
    ctx,
    l.chatNewMessage,
    actionLabel: router == null ? null : l.chatOpenAction,
    onAction: router == null ? null : () => router.push('/chat/$tripId'),
  );
}
