import '../../ui/appearance_settings.dart' show sgStrings;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/notification_provider.dart';
import '../../services/models/notification_model.dart';

import '../../ui/sg_tokens.dart';
import '../../ui/sg_text.dart';
import '../../l10n/current_strings.dart';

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
    return Scaffold(
      backgroundColor: SgColors.bg000,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          sgStringsNow().ltNotifications,
          style: TextStyle(color: SgColors.ink, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: SgColors.ink),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: () {
              context.read<NotificationProvider>().markAllAsRead();
            },
            child: Text(
              sgStringsNow().ltMarkAllRead,
              style: TextStyle(color: SgColors.goldText),
            ),
          ),
        ],
      ),
      body: Consumer<NotificationProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.notifications.isEmpty) {
            return Center(
              child: CircularProgressIndicator(color: SgColors.gold500),
            );
          }

          // A failure and an empty inbox are different things, and used to
          // look identical: the provider returned an empty list for an
          // expired token, a network error or a parse problem, and this
          // screen said "No notifications yet".
          if (provider.error != null && provider.notifications.isEmpty) {
            return _buildErrorState(provider);
          }

          if (provider.notifications.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: provider.fetchNotifications,
            color: SgColors.gold500,
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount:
                  provider.notifications.length +
                  (provider.hasNextPage ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == provider.notifications.length) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: SgColors.gold500,
                        strokeWidth: 2,
                      ),
                    ),
                  );
                }

                final notification = provider.notifications[index];
                return _NotificationTile(
                  // The provider keeps one row per id, so the id is a safe key.
                  key: ValueKey<int>(notification.id),
                  notification: notification,
                  onTap: () {
                    if (!notification.isRead) {
                      provider.markAsRead(notification.id);
                    }
                  },
                );
              },
            ),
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
            Icon(Icons.cloud_off, size: 56, color: SgColors.inkSubtle),
            const SizedBox(height: 16),
            Text(
              sgStringsNow().ltNotifLoadFail,
              style: TextStyle(
                color: SgColors.ink,
                fontSize: SgText.sizeTitle,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              provider.error!,
              style: TextStyle(color: SgColors.inkMuted),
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none, size: 80, color: SgColors.inkSubtle),
          const SizedBox(height: 16),
          Text(
            sgStringsNow().ltNoNotifications,
            style: TextStyle(
              color: SgColors.inkMuted,
              fontSize: SgText.sizeBody,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;

  const _NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        // 18 Nov: white card, hairline; an unread one has an ink edge (no cream, no pastel disc).
        color: SgColors.bg100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: notification.isRead
              ? SgColors.line
              : SgColors.lineStrong, // a quiet edge, not a black outline
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: SgColors.bg200,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  notification.isRead
                      ? Icons.notifications_none
                      : Icons.notifications_active,
                  color: notification.isRead
                      ? SgColors.inkSubtle
                      : SgColors.ink,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              color: SgColors.ink,
                              fontWeight: notification.isRead
                                  ? FontWeight.w400
                                  : FontWeight.w600,
                              fontSize: SgText.sizeBody,
                            ),
                          ),
                        ),
                        Text(
                          DateFormat('hh:mm a').format(notification.createdAt),
                          style: TextStyle(
                            color: SgColors.inkSubtle,
                            fontSize: SgText.sizeSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.message,
                      style: TextStyle(
                        color: notification.isRead
                            ? SgColors.inkSubtle
                            : SgColors.inkMuted,
                        fontSize: SgText.sizeSmall,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      DateFormat('MMM dd, yyyy').format(notification.createdAt),
                      style: TextStyle(
                        color: SgColors.inkSubtle,
                        fontSize: SgText.sizeSmall,
                      ),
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
