import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/notification_badge.dart';
import '../../data/models/notification.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _busy = false;

  Future<void> _markRead(AppNotification item) async {
    if (_busy || !item.isUnread) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(notificationRepositoryProvider).markRead(item.id);
      ref.invalidate(notificationSummaryProvider);
    } on AppFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text(failure.message),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _open(AppNotification item) async {
    if (item.isUnread) {
      await _markRead(item);
    }
    if (!mounted) {
      return;
    }
    final route = routeForNotificationSource(item.sourceType, item.sourceId);
    if (route != null) {
      await context.push<void>(route);
    }
  }

  Future<void> _markAllRead() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(notificationRepositoryProvider).markAllRead();
      ref.invalidate(notificationSummaryProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Semua notifikasi ditandai dibaca.')),
        );
      }
    } on AppFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text(failure.message),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(notificationSummaryProvider);
    final unread = value.value?.unreadCount ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Notifikasi'),
            if (unread > 0) ...[
              const SizedBox(width: 8),
              NotificationCountBadge(
                key: const Key('notifications-header-badge'),
                count: unread,
                showNotch: true,
              ),
            ],
          ],
        ),
        actions: [
          value.value?.unreadCount != null && value.value!.unreadCount > 0
              ? TextButton(
                  key: const Key('notifications-read-all'),
                  onPressed: _markAllRead,
                  child: const Text('Tandai semua'),
                )
              : IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: () => ref.invalidate(notificationSummaryProvider),
                  icon: const Icon(Icons.refresh),
                ),
        ],
      ),
      body: AsyncView<NotificationSummaryData>(
        value: value,
        onRetry: () => ref.invalidate(notificationSummaryProvider),
        builder: (data) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(notificationSummaryProvider);
              try {
                await ref.read(notificationSummaryProvider.future);
              } catch (_) {
                // Rendered by AsyncView.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${data.unreadCount} belum dibaca',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                if (data.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 64),
                    child: Text(
                      'Belum ada notifikasi.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AimsColors.muted),
                    ),
                  )
                else
                  for (final item in data.items)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        key: Key('notification-${item.id}'),
                        leading: Icon(
                          item.isUnread
                              ? Icons.notifications_active_outlined
                              : Icons.notifications_none,
                          color: item.isUnread
                              ? AimsColors.blue
                              : AimsColors.muted,
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontWeight: item.isUnread
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (item.body.isNotEmpty) Text(item.body),
                            if (item.createdAt != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  formatDateTime(item.createdAt!),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AimsColors.muted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        onTap: () => _open(item),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
