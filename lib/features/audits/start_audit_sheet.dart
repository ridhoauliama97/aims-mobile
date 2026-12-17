import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../data/models/checklist_template.dart';
import 'audit_detail_controller.dart';

class StartAuditSheet extends ConsumerStatefulWidget {
  const StartAuditSheet({super.key, required this.planId});

  final String planId;

  @override
  ConsumerState<StartAuditSheet> createState() => _StartAuditSheetState();
}

class _StartAuditSheetState extends ConsumerState<StartAuditSheet> {
  final _comment = TextEditingController();
  String? _versionId;
  String? _unitId;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit(String? versionId, String? auditeeUnitId) async {
    if (versionId == null || _submitting) {
      return;
    }
    if (auditeeUnitId == null) {
      setState(() => _error = 'Unit auditee wajib dipilih.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final executionId = await ref
        .read(auditDetailControllerProvider(widget.planId).notifier)
        .start(
          versionId: versionId,
          auditeeUnitId: auditeeUnitId,
          comment: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
        );
    if (!mounted) {
      return;
    }
    if (executionId == null) {
      final failure = ref
          .read(auditDetailControllerProvider(widget.planId))
          .value
          ?.startError;
      setState(() {
        _submitting = false;
        _error = failure?.message ?? 'Gagal memulai audit.';
      });
      return;
    }
    Navigator.of(context).pop(executionId);
  }

  @override
  Widget build(BuildContext context) {
    final templatesValue = ref.watch(checklistTemplatesProvider);
    final unitsValue = ref.watch(organizationUnitsProvider);
    final templates = templatesValue.value ?? const <ChecklistTemplate>[];
    final eligible = templates
        .where((template) => template.currentVersionId != null)
        .toList(growable: false);
    final selected = _versionId ?? autoSelectedVersion(eligible);
    final units = unitsValue.value ?? const <String, String>{};
    final plan = ref
        .watch(auditDetailControllerProvider(widget.planId))
        .value
        ?.plan;
    final selectedUnit = _unitId ?? plan?.summary.organizationUnitId;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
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
                    'Mulai Audit',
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
            const SizedBox(height: 8),
            Text(
              'Pilih checklist published yang akan dipakai.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (templatesValue.isLoading) const LinearProgressIndicator(),
            if (templatesValue.hasError)
              const Text(
                'Gagal memuat checklist. Tutup dan coba lagi.',
                style: TextStyle(color: AimsColors.nonComply),
              ),
            if (!templatesValue.isLoading &&
                !templatesValue.hasError &&
                eligible.isEmpty)
              const Text(
                'Belum ada checklist published.',
                style: TextStyle(color: AimsColors.nonComply),
              ),
            ...eligible.map((template) {
              final isSelected = selected == template.currentVersionId;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () =>
                      setState(() => _versionId = template.currentVersionId),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AimsColors.blue.withValues(alpha: 0.06)
                          : AimsColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? AimsColors.blue : AimsColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          size: 20,
                          color: isSelected
                              ? AimsColors.blue
                              : AimsColors.muted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${template.code} — ${template.name}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selectedUnit,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Unit auditee'),
              items: units.entries
                  .map(
                    (entry) => DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) => setState(() => _unitId = value),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _comment,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: AimsColors.nonComply),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: selected == null || _submitting
                  ? null
                  : () => _submit(selected, selectedUnit),
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Mulai'),
            ),
          ],
        ),
      ),
    );
  }
}
