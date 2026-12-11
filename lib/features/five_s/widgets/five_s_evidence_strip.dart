import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/theme.dart';
import '../../../data/models/attachment.dart';
import '../../../data/outbox/outbox_operation.dart';
import '../../audits/evidence_viewer.dart';
import '../../sync/sync_controller.dart';

final fiveSEvidenceListProvider =
    FutureProvider.family<List<Attachment>, String>((ref, itemId) async {
      final repository = ref.watch(fiveSEvidenceRepositoryProvider);
      ref.watch(syncControllerProvider.select((state) => state.revision));
      if (repository == null) {
        return const [];
      }
      return repository.list(itemId);
    });

final fiveSEvidenceAttachmentBytesProvider =
    FutureProvider.family<Uint8List, String>((ref, attachmentId) async {
      final repository = ref.watch(fiveSEvidenceRepositoryProvider);
      if (repository == null) {
        throw StateError('Pengguna belum masuk.');
      }
      return repository.download(attachmentId);
    });

class FiveSEvidenceStrip extends ConsumerStatefulWidget {
  const FiveSEvidenceStrip({
    super.key,
    required this.assessmentId,
    required this.itemId,
    required this.enabled,
    this.cachedCount = 0,
  });

  final String assessmentId;
  final String itemId;
  final bool enabled;
  final int cachedCount;

  @override
  ConsumerState<FiveSEvidenceStrip> createState() =>
      _FiveSEvidenceStripState();
}

class _FiveSEvidenceStripState extends ConsumerState<FiveSEvidenceStrip> {
  String _role = 'evidence';

  Future<void> _pick({required bool camera}) async {
    final picker = ref.read(mediaPickerProvider);
    final file = camera ? await picker.camera() : await picker.gallery();
    if (file == null) {
      return;
    }
    final repository = ref.read(fiveSEvidenceRepositoryProvider);
    if (repository == null) {
      return;
    }
    await repository.pickAndQueue(
      widget.assessmentId,
      widget.itemId,
      _role,
      file,
    );
    await ref.read(syncControllerProvider.notifier).syncNow();
  }

  Future<void> _openLocal(File file) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => EvidenceViewer(
          image: FileImage(file),
          title: file.uri.pathSegments.last,
        ),
      ),
    );
  }

  Future<void> _openRemote(Attachment attachment) async {
    final bytes = await ref.read(
      fiveSEvidenceAttachmentBytesProvider(attachment.attachmentId).future,
    );
    if (!mounted) {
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

  Future<void> _discardLocal(OutboxOperation operation) async {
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
    await ref.read(syncControllerProvider.notifier).discard(operation);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(syncControllerProvider);
    final queue = ref.watch(outboxQueueProvider);
    final pending =
        queue?.operations
            .where(
              (operation) =>
                  operation.module == OutboxModule.fiveS &&
                  operation.kind == OutboxKind.evidence &&
                  operation.entityId == widget.itemId,
            )
            .toList(growable: false) ??
        const <OutboxOperation>[];
    final server = ref.watch(fiveSEvidenceListProvider(widget.itemId));
    final attachments = server.value ?? const <Attachment>[];
    final total = pending.length + attachments.length;
    final shown = total > widget.cachedCount ? total : widget.cachedCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Bukti foto', style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            Text('$shown', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _RoleChip(
              label: 'Sebelum',
              value: 'before',
              selected: _role == 'before',
              enabled: widget.enabled,
              onSelected: (value) => setState(() => _role = value),
            ),
            _RoleChip(
              label: 'Sesudah',
              value: 'after',
              selected: _role == 'after',
              enabled: widget.enabled,
              onSelected: (value) => setState(() => _role = value),
            ),
            _RoleChip(
              label: 'Bukti lain',
              value: 'evidence',
              selected: _role == 'evidence',
              enabled: widget.enabled,
              onSelected: (value) => setState(() => _role = value),
            ),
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
                        : () => _openLocal(File(operation.mediaPath!)),
                    onDelete: widget.enabled
                        ? () => _discardLocal(operation)
                        : null,
                    child: operation.mediaPath == null
                        ? const Icon(Icons.broken_image_outlined)
                        : Image.file(
                            File(operation.mediaPath!),
                            fit: BoxFit.cover,
                          ),
                  ),
                for (final attachment in attachments)
                  _Thumb(
                    onTap: attachment.contentType.startsWith('image/')
                        ? () => _openRemote(attachment)
                        : null,
                    child: attachment.contentType.startsWith('image/')
                        ? Consumer(
                            builder: (context, ref, child) {
                              return ref
                                  .watch(
                                    fiveSEvidenceAttachmentBytesProvider(
                                      attachment.attachmentId,
                                    ),
                                  )
                                  .when(
                                    data: (bytes) => Image.memory(
                                      bytes,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              const Icon(
                                                Icons.broken_image_outlined,
                                              ),
                                    ),
                                    loading: () => const Center(
                                      child: SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                                    error: (error, stackTrace) =>
                                        const Icon(
                                          Icons.broken_image_outlined,
                                        ),
                                  );
                            },
                          )
                        : const Icon(
                            Icons.insert_drive_file_outlined,
                            color: AimsColors.muted,
                          ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.enabled
                    ? () => _pick(camera: true)
                    : null,
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Kamera'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.enabled
                    ? () => _pick(camera: false)
                    : null,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Galeri'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final String label;
  final String value;
  final bool selected;
  final bool enabled;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: enabled ? (_) => onSelected(value) : null,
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
              top: 0,
              right: 0,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Tooltip(
                  message: 'Hapus foto',
                  child: InkWell(
                    onTap: onDelete,
                    customBorder: const CircleBorder(),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
