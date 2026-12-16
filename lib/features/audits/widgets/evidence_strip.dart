import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/theme.dart';
import '../../../data/models/attachment.dart';
import '../../../data/outbox/outbox_operation.dart';
import '../../sync/sync_controller.dart';
import '../evidence_viewer.dart';

final evidenceListProvider = FutureProvider.family<List<Attachment>, String>((ref, itemId) async {
  final repository = ref.watch(evidenceRepositoryProvider);
  ref.watch(syncControllerProvider.select((state) => state.lastStatus));
  if (repository == null) {
    return const [];
  }
  return repository.list(itemId);
});

final attachmentBytesProvider = FutureProvider.family<Uint8List, String>((ref, attachmentId) async {
  final repository = ref.watch(evidenceRepositoryProvider);
  if (repository == null) {
    throw StateError('Pengguna belum masuk.');
  }
  return repository.download(attachmentId);
});

class EvidenceStrip extends ConsumerWidget {
  const EvidenceStrip({
    super.key,
    required this.executionId,
    required this.itemId,
    required this.enabled,
    this.disabledMessage,
  });

  final String executionId;
  final String itemId;
  final bool enabled;
  final String? disabledMessage;

  Future<void> _pick(BuildContext context, WidgetRef ref, {required bool camera}) async {
    final picker = ref.read(mediaPickerProvider);
    final file = camera ? await picker.camera() : await picker.gallery();
    if (file == null) {
      return;
    }
    final repository = ref.read(evidenceRepositoryProvider);
    if (repository == null) {
      return;
    }
    await repository.pickAndQueue(executionId, itemId, file);
    await ref.read(syncControllerProvider.notifier).syncNow();
  }

  Future<void> _openLocal(BuildContext context, File file) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => EvidenceViewer(
          image: FileImage(file),
          title: file.uri.pathSegments.last,
        ),
      ),
    );
  }

  Future<void> _openRemote(
    BuildContext context,
    WidgetRef ref,
    Attachment attachment,
  ) async {
    final bytes = await ref.read(attachmentBytesProvider(attachment.attachmentId).future);
    if (!context.mounted) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => EvidenceViewer(
          image: MemoryImage(bytes),
          title: attachment.fileName,
        ),
      ),
    );
  }

  Future<void> _discardLocal(
    BuildContext context,
    WidgetRef ref,
    OutboxOperation operation,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus foto?'),
        content: const Text('Foto yang belum terunggah akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    final path = operation.mediaPath;
    if (path != null) {
      await ref.read(mediaStorageProvider)?.delete(path);
    }
    await ref.read(outboxQueueProvider)?.remove(operation.id);
    await ref.read(syncControllerProvider.notifier).syncNow();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncControllerProvider);
    final queue = ref.watch(outboxQueueProvider);
    final pending =
        queue?.operations
            .where(
              (operation) =>
                  operation.kind == OutboxKind.evidence && operation.entityId == itemId,
            )
            .toList(growable: false) ??
        const <OutboxOperation>[];
    final server = ref.watch(evidenceListProvider(itemId));
    final attachments = server.value ?? const <Attachment>[];
    final total = pending.length + attachments.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Bukti foto', style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            Text('$total', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
        const SizedBox(height: 8),
        if (total == 0)
          Text('Belum ada foto.', style: Theme.of(context).textTheme.bodySmall)
        else
          SizedBox(
            height: 84,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final operation in pending)
                  _Thumb(
                    onTap: operation.mediaPath == null
                        ? null
                        : () => _openLocal(context, File(operation.mediaPath!)),
                    onDelete: () => _discardLocal(context, ref, operation),
                    child: operation.mediaPath == null
                        ? const Icon(Icons.broken_image_outlined)
                        : Image.file(File(operation.mediaPath!), fit: BoxFit.cover),
                  ),
                for (final attachment in attachments)
                  _Thumb(
                    onTap: attachment.contentType.startsWith('image/')
                        ? () => _openRemote(context, ref, attachment)
                        : null,
                    child: attachment.contentType.startsWith('image/')
                        ? Consumer(
                            builder: (context, ref, child) {
                              return ref
                                  .watch(attachmentBytesProvider(attachment.attachmentId))
                                  .when(
                                    data: (bytes) => Image.memory(
                                      bytes,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) =>
                                          const Icon(Icons.broken_image_outlined),
                                    ),
                                    loading: () => const Center(
                                      child: SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      ),
                                    ),
                                    error: (error, stackTrace) =>
                                        const Icon(Icons.broken_image_outlined),
                                  );
                            },
                          )
                        : const Icon(Icons.insert_drive_file_outlined, color: AimsColors.muted),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: enabled ? () => _pick(context, ref, camera: true) : null,
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Kamera'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: enabled ? () => _pick(context, ref, camera: false) : null,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Galeri'),
              ),
            ),
          ],
        ),
        if (!enabled)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              disabledMessage ?? 'Pilih jawaban dulu sebelum menambah foto.',
              style: const TextStyle(fontSize: 12, color: AimsColors.muted),
            ),
          ),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.child, required this.onTap, this.onDelete});

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 76,
      height: 76,
      margin: const EdgeInsets.only(right: 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AimsColors.border),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          InkWell(onTap: onTap, child: child),
          if (onDelete != null)
            Positioned(
              top: 2,
              right: 2,
              child: GestureDetector(
                onTap: onDelete,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 13, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
