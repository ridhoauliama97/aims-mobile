import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../data/models/audit_plan_draft.dart';
import 'audit_detail_controller.dart';
import 'audit_schedule_conflict.dart';

class ScheduleAuditSheet extends ConsumerStatefulWidget {
  const ScheduleAuditSheet({super.key, required this.planId});

  final String planId;

  @override
  ConsumerState<ScheduleAuditSheet> createState() =>
      _ScheduleAuditSheetState();
}

class _ScheduleAuditSheetState extends ConsumerState<ScheduleAuditSheet> {
  final _location = TextEditingController();
  late DateTime _start;
  late DateTime _end;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _start = DateTime(now.year, now.month, now.day + 1, 8);
    _end = _start.add(const Duration(hours: 4));
  }

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool start}) async {
    final current = start ? _start : _end;
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null || !mounted) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) {
      return;
    }
    setState(() {
      final value = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      if (start) {
        _start = value;
      } else {
        _end = value;
      }
      _error = null;
    });
  }

  Future<List<AuditScheduleConflict>> _auditorConflicts() async {
    final plan = ref
        .read(auditDetailControllerProvider(widget.planId))
        .value
        ?.plan;
    final lead = plan?.summary.leadAuditorUserId;
    if (plan == null || lead == null) {
      return const [];
    }
    try {
      final result = await ref
          .read(auditPlanApiProvider)
          .listPlans(mine: false, pageSize: 100);
      return findAuditScheduleConflicts(
        plans: result.items,
        currentPlanId: widget.planId,
        leadAuditorUserId: lead,
        organizationUnitId: plan.summary.organizationUnitId,
        start: _start,
        end: _end,
      );
    } catch (_) {
      // Conflict check is advisory; a lookup failure must not block saving.
      return const [];
    }
  }

  Future<bool> _confirmConflicts(List<AuditScheduleConflict> conflicts) async {
    final details = conflicts
        .map(
          (c) =>
              '• ${c.planNo} · ${c.title} (${formatDateRange(c.plannedStart, c.plannedEnd)}) — ${c.reason}',
        )
        .join('\n');
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konflik jadwal audit'),
        content: Text(
          'Ada rencana audit aktif lain yang bentrok pada tanggal tersebut:\n\n$details\n\nTetap simpan jadwal ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Tetap simpan'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    if (!_end.isAfter(_start)) {
      setState(() => _error = 'Waktu selesai harus setelah waktu mulai.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final conflicts = await _auditorConflicts();
    if (!mounted) {
      return;
    }
    if (conflicts.isNotEmpty) {
      final proceed = await _confirmConflicts(conflicts);
      if (!mounted) {
        return;
      }
      if (!proceed) {
        setState(() => _saving = false);
        return;
      }
    }
    final ok = await ref
        .read(auditDetailControllerProvider(widget.planId).notifier)
        .schedule(
          AuditScheduleDraft(
            scheduledStart: _start,
            scheduledEnd: _end,
            location: _location.text.trim(),
          ),
        );
    if (!mounted) {
      return;
    }
    if (!ok) {
      final failure = ref
          .read(auditDetailControllerProvider(widget.planId))
          .value
          ?.transitionError;
      setState(() {
        _saving = false;
        _error = failure?.message ?? 'Jadwal audit gagal disimpan.';
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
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
                    'Jadwal Audit',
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
            const SizedBox(height: 12),
            _ScheduleField(
              label: 'Mulai',
              value: formatDateTime(_start),
              onTap: () => _pick(start: true),
            ),
            const SizedBox(height: 10),
            _ScheduleField(
              label: 'Selesai',
              value: formatDateTime(_end),
              onTap: () => _pick(start: false),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _location,
              decoration: const InputDecoration(
                labelText: 'Lokasi',
                hintText: 'Mis. Ruang rapat produksi',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: AimsColors.nonComply),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan Jadwal'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleField extends StatelessWidget {
  const _ScheduleField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Row(
          children: [
            const Icon(
              Icons.event_outlined,
              size: 18,
              color: AimsColors.muted,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(value)),
            const Icon(Icons.chevron_right, size: 18),
          ],
        ),
      ),
    );
  }
}
