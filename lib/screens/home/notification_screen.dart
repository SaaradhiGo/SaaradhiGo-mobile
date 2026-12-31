import '../../ui/appearance_settings.dart' show sgStrings;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../navigation/notification_routes.dart';
import '../../providers/notification_provider.dart';
import '../../services/models/notification_model.dart';

import '../../ui/sg_tokens.dart';
import '../../ui/sg_text.dart';
import '../../l10n/current_strings.dart';

/// The rider's inbox (23 Dec redesign): grouped by day, one flat row per
/// message with an icon for what it is about, the time on the right and a
/// gold dot while unread. No boxed cards, no repeated date on every row.
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().fetchNotifications();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final provider = context.read<NotificationProvider>();
      if (provider.hasNextPage && !provider.isFetchingMore) {
        provider.fetchNotifications(isRefresh: false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final hasUnread = provider.notifications.any((n) => !n.isRead);
    return Scaffold(
      backgroundColor: SgColors.bg000,
      appBar: AppBar(
        backgroundColor: SgColors.bg000,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        title: Text(
          sgStringsNow().ltNotifications,
          style: SgText.title.copyWith(color: SgColors.ink),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: SgColors.ink),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: provider.markAllAsRead,
              child: Text(
                sgStringsNow().ltMarkAllRead,
                style: SgText.label.copyWith(color: SgColors.goldText),
              ),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: _body(provider),
    );
  }

  Widget _body(NotificationProvider provider) {
    if (provider.isLoading && provider.notifications.isEmpty) {
      return Center(child: CircularProgressIndicator(color: SgColors.gold500));
    }
    // A failure and an empty inbox are different things, and used to look
    // identical: the provider returned an empty list for an expired token, a
    // network error or a parse problem, and this screen said "No
    // notifications yet".
    if (provider.error != null && provider.notifications.isEmpty) {
      return _buildErrorState(provider);
    }
    if (provider.notifications.isEmpty) {
      return _buildEmptyState();
    }

    final rows = notificationRows(provider.notifications, DateTime.now());
    return RefreshIndicator(
      onRefresh: provider.fetchNotifications,
      color: SgColors.gold500,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: rows.length + (provider.hasNextPage ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == rows.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(
                  color: SgColors.gold500,
                  strokeWidth: 2,
                ),
              ),
            );
          }
          final row = rows[index];
          if (row.day != null) return _DayHeader(row.day!);
          final notification = row.notification!;
          return NotificationRow(
            // The provider keeps one row per id, so the id is a safe key.
            key: ValueKey<int>(notification.id),
            notification: notification,
            showDivider: row.dividerBelow,
            onTap: () {
              if (!notification.isRead) provider.markAsRead(notification.id);
              final where = notificationLocation(
                event: notification.event,
                tripId: notification.tripId,
              );
              // Nothing to open: the list is the right screen already.
              if (where != '/notifications') context.push(where);
            },
          );
        },
      ),
    );
  }

  Widget _buildErrorState(NotificationProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off, size: 48, color: SgColors.inkSubtle),
            const SizedBox(height: 16),
            Text(
              sgStringsNow().ltNotifLoadFail,
              style: SgText.title.copyWith(color: SgColors.ink),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              provider.error!,
              style: SgText.small.copyWith(color: SgColors.inkMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => provider.fetchNotifications(),
              icon: const Icon(Icons.refresh),
              label: Text(sgStrings(context).tryAgain),
              style: ElevatedButton.styleFrom(
                backgroundColor: SgColors.gold500,
                foregroundColor: SgColors.onGold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: SgColors.bg200,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_none,
                size: 28,
                color: SgColors.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              sgStringsNow().ltNoNotifications,
              style: SgText.title.copyWith(color: SgColors.ink),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              sgStringsNow().notifEmptyHint,
              style: SgText.small.copyWith(color: SgColors.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// One entry of the inbox list: a day header or a notification.
class NotificationListRow {
  const NotificationListRow.day(this.day)
    : notification = null,
      dividerBelow = false;
  const NotificationListRow.item(this.notification, {this.dividerBelow = true})
    : day = null;

  final String? day;
  final NotificationModel? notification;
  final bool dividerBelow;
}

/// Groups [items] (newest first) under "Today", "Yesterday" or a date, in
/// the device's local time. The last row of a day has no divider under it.
List<NotificationListRow> notificationRows(
  List<NotificationModel> items,
  DateTime now,
) {
  final rows = <NotificationListRow>[];
  DateTime? current;
  for (var i = 0; i < items.length; i++) {
    final local = items[i].createdAt.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    if (day != current) {
      current = day;
      rows.add(NotificationListRow.day(dayLabel(day, now)));
    }
    final next = i + 1 < items.length ? items[i + 1].createdAt.toLocal() : null;
    final sameDayNext =
        next != null &&
        next.year == day.year &&
        next.month == day.month &&
        next.day == day.day;
    rows.add(NotificationListRow.item(items[i], dividerBelow: sameDayNext));
  }
  return rows;
}

/// "Today", "Yesterday", "Mon, Dec 22" this year, "Dec 22, 2025" before.
String dayLabel(DateTime day, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return sgStringsNow().notifToday;
  if (diff == 1) return sgStringsNow().notifYesterday;
  return day.year == now.year
      ? DateFormat('EEE, MMM d').format(day)
      : DateFormat('MMM d, yyyy').format(day);
}

/// Sentence case for titles the server stored in Title Case before 22 Dec
/// ("Ride Cancelled" -> "Ride cancelled"). Words in capitals (QA, OTP) stay.
String sentenceCaseTitle(String title) {
  final words = title.trim().split(RegExp(r'\s+'));
  if (words.isEmpty || words.first.isEmpty) return title;
  return [
    words.first,
    for (final w in words.skip(1))
      w.length > 1 && w == w.toUpperCase() ? w : w.toLowerCase(),
  ].join(' ');
}

/// The icon for what a notification is about, read from its title and text.
IconData notificationIcon(NotificationModel n) {
  final text = '${n.title} ${n.message}'.toLowerCase();
  if (text.contains('cancel')) return Icons.close_rounded;
  if (text.contains('receipt') ||
      text.contains('charged') ||
      text.contains('payment') ||
      text.contains('refund') ||
      text.contains('card')) {
    return Icons.receipt_long_outlined;
  }
  if (text.contains('driver') ||
      text.contains('ride') ||
      text.contains('trip') ||
      text.contains('arriv')) {
    return Icons.directions_car_outlined;
  }
  if (text.contains('safety') || text.contains('sos')) {
    return Icons.shield_outlined;
  }
  return Icons.notifications_none;
}

class _DayHeader extends StatelessWidget {
  const _DayHeader(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
        child: Text(
          label,
          style: SgText.label.copyWith(color: SgColors.inkMuted),
        ),
      ),
    );
  }
}

class NotificationRow extends StatelessWidget {
  const NotificationRow({
    super.key,
    required this.notification,
    required this.onTap,
    this.showDivider = true,
  });

  final NotificationModel notification;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    final time = DateFormat('h:mm a').format(notification.createdAt.toLocal());
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: showDivider
                ? Border(bottom: BorderSide(color: SgColors.divider))
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: SgColors.bg200,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  notificationIcon(notification),
                  size: 20,
                  color: SgColors.ink,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            sentenceCaseTitle(notification.title),
                            style: SgText.body.copyWith(
                              color: SgColors.ink,
                              fontWeight: unread
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            time,
                            style: SgText.small.copyWith(
                              color: SgColors.inkSubtle,
                            ),
                          ),
                        ),
                        if (unread) ...[
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 9),
                            child: Container(
                              key: const Key('notification_unread_dot'),
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: SgColors.gold500,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notification.message,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: SgText.small.copyWith(color: SgColors.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
