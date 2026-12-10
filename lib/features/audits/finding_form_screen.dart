import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models/finding.dart';
import 'finding_controller.dart';

class FindingFormScreen extends ConsumerStatefulWidget {
  const FindingFormScreen({
    super.key,
    required this.executionId,
    required this.itemId,
  });

  final String executionId;
  final String itemId;

  @override
  ConsumerState<FindingFormScreen> createState() => _FindingFormScreenState();
}

class _FindingFormScreenState extends ConsumerState<FindingFormScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _condition = TextEditingController();
  final _criteria = TextEditingController();
  final _cause = TextEditingController();
  final _impact = TextEditingController();
  final _recommendation = TextEditingController();
  DateTime? _dueDate;

  ({String executionId, String itemId}) get _key =>
      (executionId: widget.executionId, itemId: widget.itemId);

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _condition.dispose();
    _criteria.dispose();
    _cause.dispose();
    _impact.dispose();
    _recommendation.dispose();
    super.dispose();
  }

  String? _formatDate(DateTime? date) {
    if (date == null) {
      return null;
    }
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now.add(const Duration(days: 14)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _submit() async {
    final saved = await ref
        .read(findingControllerProvider(_key).notifier)
        .submit(
          FindingDraft(
            title: _title.text,
            description: _description.text,
            conditionFound: _condition.text,
            criteria: _criteria.text,
            causeSummary: _cause.text,
            impact: _impact.text,
            recommendation: _recommendation.text,
            dueDate: _formatDate(_dueDate),
          ),
        );
    if (saved && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(findingControllerProvider(_key));
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Temuan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            'Temuan akan dikirim dan disinkronkan otomatis.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            decoration: const InputDecoration(
              labelText: 'Judul temuan (opsional)',
              hintText: 'Kosongkan untuk memakai judul otomatis',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _description,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Deskripsi'),
          ),
          const SizedBox(height: 12),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Detail tambahan (opsional)'),
            children: [
              TextField(
                controller: _condition,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Kondisi ditemukan'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _criteria,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Kriteria'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _cause,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Penyebab'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _impact,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Dampak'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _recommendation,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Rekomendasi'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: const Text('Jatuh tempo'),
            subtitle: Text(_dueDate == null ? 'Belum ditetapkan' : _formatDate(_dueDate)!),
            trailing: TextButton(
              onPressed: _pickDueDate,
              child: const Text('Pilih'),
            ),
          ),
          if (state.error != null) ...[
            const SizedBox(height: 8),
            Text(
              state.error!.message,
              style: const TextStyle(color: AimsColors.nonComply),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: state.saving ? null : _submit,
            child: state.saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Simpan Temuan'),
          ),
        ],
      ),
    );
  }
}
