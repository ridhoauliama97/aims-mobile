import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../data/outbox/outbox_operation.dart';
import 'sync_controller.dart';

class SyncSheet extends ConsumerWidget {
  const SyncSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncControllerProvider);
    final queue = ref.watch(outboxQueueProvider);
    final operations = queue?.operations ?? const <OutboxOperation>[];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Sinkronisasi',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              '${operations.length} perubahan tertunda',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (sync.syncing) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: const LinearProgressIndicator(
                  key: Key('sync-sheet-progress'),
                  minHeight: 5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Menyinkronkan ${operations.length} perubahan...',
                key: const Key('sync-sheet-progress-label'),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AimsColors.navy),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('sync-sheet-now'),
              onPressed: sync.syncing
                  ? null
                  : () => ref.read(syncControllerProvider.notifier).syncNow(),
              style: sync.syncing
                  ? FilledButton.styleFrom(
                      disabledBackgroundColor: AimsColors.blue,
                      disabledForegroundColor: Colors.white,
                    )
                  : null,
              child: sync.syncing
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text('Menyinkronkan...'),
                      ],
                    )
                  : const Text('Sinkron sekarang'),
            ),
            const SizedBox(height: 16),
            if (operations.isEmpty)
              Text(
                'Tidak ada perubahan tertunda.',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              ...operations.map(
                (operation) => _OperationTile(operation: operation),
              ),
          ],
        ),
      ),
    );
  }
}

class _OperationTile extends ConsumerWidget {
  const _OperationTile({required this.operation});

  final OutboxOperation operation;

  String get _label {
    if (operation.module == OutboxModule.finding) {
      return operation.kind == OutboxKind.evidence
          ? 'Foto bukti temuan'
          : 'Temuan';
    }
    if (operation.module == OutboxModule.capa) {
      return operation.kind == OutboxKind.evidence
          ? 'Foto bukti CAPA'
          : 'Tindak lanjut CAPA';
    }
    if (operation.module == OutboxModule.p3) {
      return operation.kind == OutboxKind.evidence
          ? 'Foto bukti P3'
          : 'Penilaian P3';
    }
    return switch (operation.kind) {
      OutboxKind.respond => 'Jawaban item',
      OutboxKind.evidence => 'Foto bukti',
      OutboxKind.finding => 'Temuan',
      OutboxKind.fiveSItem => 'Penilaian 5S',
      OutboxKind.p3Item => 'Penilaian P3',
      OutboxKind.capaField => 'Tindak lanjut CAPA',
    };
  }

  Future<void> _discard(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buang perubahan?'),
        content: const Text('Perubahan yang belum tersinkron akan hilang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(syncControllerProvider.notifier).discard(operation);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AimsColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: operation.failed ? AimsColors.nonComply : AimsColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                operation.entityId.substring(
                  0,
                  operation.entityId.length < 8 ? operation.entityId.length : 8,
                ),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            operation.failed
                ? (operation.lastError ?? 'Gagal disinkronkan.')
                : 'Menunggu sinkron.',
            style: TextStyle(
              fontSize: 13,
              color: operation.failed ? AimsColors.nonComply : AimsColors.muted,
            ),
          ),
          if (operation.failed)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => ref
                      .read(syncControllerProvider.notifier)
                      .retry(operation),
                  child: const Text('Coba lagi'),
                ),
                TextButton(
                  onPressed: () => _discard(context, ref),
                  child: const Text('Buang'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
