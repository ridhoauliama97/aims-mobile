import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../sync/sync_controller.dart';
import 'audit_detail_controller.dart';
import 'checklist_controller.dart';
import 'submit_guard.dart';

class SubmitDialog extends ConsumerStatefulWidget {
  const SubmitDialog({
    super.key,
    required this.planId,
    required this.executionId,
  });

  final String planId;
  final String executionId;

  @override
  ConsumerState<SubmitDialog> createState() => _SubmitDialogState();
}

class _SubmitDialogState extends ConsumerState<SubmitDialog> {
  final _comment = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(auditDetailControllerProvider(widget.planId).notifier)
          .clearSubmitError(),
    );
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final saved = await ref
        .read(auditDetailControllerProvider(widget.planId).notifier)
        .submit(comment: _comment.text);
    if (saved && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final checklist = ref.watch(checklistControllerProvider(widget.executionId));
    final sync = ref.watch(syncControllerProvider);
    final detail = ref.watch(auditDetailControllerProvider(widget.planId));
    final execution = checklist.value?.execution;
    final guard = execution == null
        ? null
        : SubmitGuard.canSubmit(execution: execution, pendingCount: sync.pending);
    final unanswered = guard?.unanswered ?? 0;
    final answered = execution == null
        ? 0
        : execution.items.where((item) => item.response != null).length;
    final photos = execution == null
        ? 0
        : execution.items.fold<int>(0, (sum, item) => sum + item.evidenceCount);
    final findings = execution == null
        ? 0
        : execution.items.where((item) => item.finding != null).length;

    return AlertDialog(
      title: const Text('Ajukan Audit'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (execution == null)
              checklist.hasError
                  ? const Text(
                      'Gagal memuat checklist. Tutup dan coba lagi.',
                      style: TextStyle(fontSize: 13, color: AimsColors.nonComply),
                    )
                  : const LinearProgressIndicator()
            else ...[
              Text('$answered/${execution.items.length} item terjawab'),
              const SizedBox(height: 2),
              Text('$photos foto · $findings temuan'),
              if (sync.pending > 0) ...[
                const SizedBox(height: 8),
                const Text(
                  'Sinkronkan dulu sebelum mengajukan audit.',
                  style: TextStyle(fontSize: 13, color: AimsColors.pending),
                ),
              ],
              if (unanswered > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Masih ada $unanswered item belum dijawab. Server akan menolak jika semua item wajib dijawab.',
                  style: const TextStyle(fontSize: 13, color: AimsColors.pending),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _comment,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
              ),
            ],
            if (detail.value?.submitError != null) ...[
              const SizedBox(height: 10),
              Text(
                detail.value!.submitError!.message,
                style: const TextStyle(fontSize: 13, color: AimsColors.nonComply),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: guard?.allowed == true && !(detail.value?.submitting ?? false)
              ? _submit
              : null,
          child: detail.value?.submitting ?? false
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(unanswered > 0 ? 'Tetap ajukan' : 'Ajukan'),
        ),
      ],
    );
  }
}
