import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models/audit_log.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

class AuditTrailScreen extends ConsumerWidget {
  const AuditTrailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    final canRead = profile == null || can(profile, 'audit_logs:read');
    if (!canRead) {
      return Scaffold(
        appBar: AppBar(title: const Text('Audit Trail')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses audit trail.'),
        ),
      );
    }
    final value = ref.watch(auditLogListProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Audit Trail'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(auditLogListProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<List<AuditLogEntry>>(
        value: value,
        onRetry: () => ref.invalidate(auditLogListProvider),
        builder: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Text(
                'Belum ada catatan audit trail.',
                style: TextStyle(color: AimsColors.muted),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(auditLogListProvider);
              try {
                await ref.read(auditLogListProvider.future);
              } catch (_) {
                // Rendered by AsyncView.
              }
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              itemCount: items.length,
              separatorBuilder: (context, index) =>
                  const Divider(height: 1),
              itemBuilder: (context, index) {
                final entry = items[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.action),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${entry.entityType}${entry.entityId == null ? '' : ' · ${entry.entityId}'}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        [
                          if (entry.outcome != null && entry.outcome!.isNotEmpty)
                            entry.outcome!,
                          if (entry.occurredAt != null)
                            formatDateTime(entry.occurredAt!),
                          if (entry.actorUserId != null)
                            'Oleh ${entry.actorUserId}',
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AimsColors.muted,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
