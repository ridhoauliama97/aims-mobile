import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/outbox/sync_engine.dart';
import 'sync_controller.dart';
import 'sync_sheet.dart';

class SyncBanner extends ConsumerWidget {
  const SyncBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncControllerProvider);
    final problem =
        sync.lastStatus == SyncStatus.failed ||
        sync.lastStatus == SyncStatus.unauthorized ||
        sync.lastStatus == SyncStatus.transient;
    final visible =
        sync.syncing ||
        sync.pending > 0 ||
        sync.lastStatus == SyncStatus.offline ||
        sync.lastStatus == SyncStatus.failed ||
        sync.lastStatus == SyncStatus.unauthorized ||
        sync.lastStatus == SyncStatus.transient;
    if (!visible) {
      return const SizedBox.shrink();
    }

    final color = sync.syncing
        ? AimsColors.blue
        : problem
        ? AimsColors.nonComply
        : AimsColors.pending;
    final label = sync.syncing
        ? (sync.pending > 0
              ? 'Menyinkronkan ${sync.pending} perubahan...'
              : 'Menyinkronkan...')
        : switch (sync.lastStatus) {
            SyncStatus.offline =>
              'Offline — ${sync.pending} perubahan tersimpan',
            SyncStatus.failed =>
              'Sinkronisasi gagal — ${sync.pending} perubahan tertunda',
            SyncStatus.unauthorized =>
              'Sesi berakhir — masuk ulang untuk sinkron',
            SyncStatus.transient => 'Sedang diproses — mencoba lagi',
            _ => '${sync.pending} perubahan menunggu sinkron',
          };

    return Material(
      color: color.withValues(alpha: 0.1),
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: AimsColors.paper,
          builder: (context) => const SyncSheet(),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    sync.syncing
                        ? Icons.sync
                        : problem
                        ? Icons.error_outline
                        : Icons.cloud_upload_outlined,
                    size: 18,
                    color: color,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AimsColors.ink,
                      ),
                    ),
                  ),
                  if (sync.syncing)
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    )
                  else
                    Icon(Icons.chevron_right, size: 18, color: color),
                ],
              ),
            ),
            if (sync.syncing)
              LinearProgressIndicator(
                key: const Key('sync-banner-progress'),
                minHeight: 2,
                color: AimsColors.blue,
                backgroundColor: AimsColors.blue.withValues(alpha: 0.12),
              ),
          ],
        ),
      ),
    );
  }
}
