import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models/p3_records.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

class P3CoachingScreen extends ConsumerStatefulWidget {
  const P3CoachingScreen({super.key});

  @override
  ConsumerState<P3CoachingScreen> createState() => _P3CoachingScreenState();
}

class _P3CoachingScreenState extends ConsumerState<P3CoachingScreen> {
  bool _busy = false;

  Future<void> _openForm(CoachingRecord? existing) async {
    final employees = ref.read(p3EmployeesProvider).value ?? const {};
    final units = ref.read(organizationUnitsProvider).value ?? const {};
    final result = await showModalBottomSheet<
      ({String coachId, String unitId, String? type, String? topic, String? notes})
    >(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AimsColors.paper,
      builder: (context) => _CoachingFormSheet(
        existing: existing,
        employees: employees,
        units: units,
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    await _run(
      () {
        final repo = ref.read(p3RecordRepositoryProvider);
        if (existing == null) {
          return repo.createCoaching({
            'coach_employee_id': result.coachId,
            'organization_unit_id': result.unitId,
            'coaching_type': ?result.type,
            'topic': ?result.topic,
            'notes': ?result.notes,
          });
        }
        return repo.updateCoaching(existing.id, {
          'coaching_type': result.type,
          'topic': result.topic,
          'notes': result.notes,
        });
      },
      successMessage: existing == null
          ? 'Catatan coaching dibuat.'
          : 'Catatan coaching diperbarui.',
    );
  }

  Future<void> _run(Future<void> Function() action, {required String successMessage}) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
      ref.invalidate(p3CoachingListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage)),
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
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text('Terjadi kesalahan. Coba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _openDetail(CoachingRecord record, bool canUpdate) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AimsColors.paper,
      builder: (context) => _CoachingDetailSheet(
        record: record,
        canUpdate: canUpdate,
        onEdit: () {
          Navigator.of(context).pop();
          _openForm(record);
        },
        onChanged: () => ref.invalidate(p3CoachingListProvider),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    if (profile != null && !can(profile, 'coaching_records:read')) {
      return Scaffold(
        appBar: AppBar(title: const Text('Coaching P3')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses coaching P3.'),
        ),
      );
    }
    final canCreate = profile != null && can(profile, 'coaching_records:create');
    final canUpdate = profile != null && can(profile, 'coaching_records:update');
    final employees = ref.watch(p3EmployeesProvider).value ?? const {};
    ref.watch(organizationUnitsProvider);
    final value = ref.watch(p3CoachingListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Coaching P3'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(p3CoachingListProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              key: const Key('p3-coaching-new'),
              onPressed: _busy ? null : () => _openForm(null),
              icon: const Icon(Icons.add),
              label: const Text('Coaching baru'),
            )
          : null,
      body: AsyncView<List<CoachingRecord>>(
        value: value,
        onRetry: () => ref.invalidate(p3CoachingListProvider),
        builder: (records) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(p3CoachingListProvider);
              try {
                await ref.read(p3CoachingListProvider.future);
              } catch (_) {
                // Rendered by AsyncView.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                if (records.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 64),
                    child: Text(
                      'Belum ada catatan coaching.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AimsColors.muted),
                    ),
                  )
                else
                  for (final record in records)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        key: Key('p3-coaching-${record.id}'),
                        title: Text(
                          record.topic?.trim().isNotEmpty == true
                              ? record.topic!
                              : record.coachingNo,
                        ),
                        subtitle: Text(
                          [
                            record.coachingNo,
                            employees[record.coachEmployeeId] ?? 'Coach',
                            if (record.coachedAt != null)
                              formatDate(record.coachedAt!),
                            if (record.coachingType != null &&
                                record.coachingType!.isNotEmpty)
                              record.coachingType!,
                          ].join(' · '),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _openDetail(record, canUpdate),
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

class _CoachingFormSheet extends StatefulWidget {
  const _CoachingFormSheet({
    required this.existing,
    required this.employees,
    required this.units,
  });

  final CoachingRecord? existing;
  final Map<String, String> employees;
  final Map<String, String> units;

  @override
  State<_CoachingFormSheet> createState() => _CoachingFormSheetState();
}

class _CoachingFormSheetState extends State<_CoachingFormSheet> {
  late final TextEditingController _type;
  late final TextEditingController _topic;
  late final TextEditingController _notes;
  String? _coachId;
  String? _unitId;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = TextEditingController(text: existing?.coachingType ?? '');
    _topic = TextEditingController(text: existing?.topic ?? '');
    _notes = TextEditingController(text: existing?.notes ?? '');
    _coachId = existing?.coachEmployeeId;
    _unitId = existing?.organizationUnitId;
  }

  @override
  void dispose() {
    _type.dispose();
    _topic.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    final existing = widget.existing;
    if (existing == null) {
      if (_coachId == null || _coachId!.isEmpty) {
        setState(() => _error = 'Pilih coach.');
        return;
      }
      if (_unitId == null || _unitId!.isEmpty) {
        setState(() => _error = 'Pilih unit organisasi.');
        return;
      }
    }
    final type = _type.text.trim();
    final topic = _topic.text.trim();
    final notes = _notes.text.trim();
    Navigator.of(context).pop((
      coachId: _coachId ?? '',
      unitId: _unitId ?? '',
      type: type.isEmpty ? null : type,
      topic: topic.isEmpty ? null : topic,
      notes: notes.isEmpty ? null : notes,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                existing == null ? 'Coaching baru' : 'Ubah coaching',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              if (existing == null) ...[
                DropdownButtonFormField<String>(
                  key: const Key('coaching-form-coach'),
                  initialValue: _coachId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Coach'),
                  items: [
                    for (final entry in widget.employees.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(
                          entry.value.isEmpty ? entry.key : entry.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _coachId = value),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  key: const Key('coaching-form-unit'),
                  initialValue: _unitId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Unit organisasi',
                  ),
                  items: [
                    for (final entry in widget.units.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(
                          entry.value.isEmpty ? entry.key : entry.value,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _unitId = value),
                ),
              ] else ...[
                Text(
                  'Coach: ${widget.employees[existing.coachEmployeeId] ?? existing.coachEmployeeId}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
              ],
              const SizedBox(height: 10),
              TextField(
                key: const Key('coaching-form-type'),
                controller: _type,
                decoration: const InputDecoration(
                  labelText: 'Jenis coaching (opsional)',
                  hintText: 'Mis. coaching standar kerja',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('coaching-form-topic'),
                controller: _topic,
                decoration: const InputDecoration(
                  labelText: 'Topik (opsional)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('coaching-form-notes'),
                controller: _notes,
                maxLines: 3,
                minLines: 1,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AimsColors.nonComply,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton(
                key: const Key('coaching-form-submit'),
                onPressed: _submit,
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoachingDetailSheet extends ConsumerStatefulWidget {
  const _CoachingDetailSheet({
    required this.record,
    required this.canUpdate,
    required this.onEdit,
    required this.onChanged,
  });

  final CoachingRecord record;
  final bool canUpdate;
  final VoidCallback onEdit;
  final VoidCallback onChanged;

  @override
  ConsumerState<_CoachingDetailSheet> createState() =>
      _CoachingDetailSheetState();
}

class _CoachingDetailSheetState extends ConsumerState<_CoachingDetailSheet> {
  CoachingRecord? _detail;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await ref
          .read(p3RecordRepositoryProvider)
          .coachingDetail(widget.record.id);
      if (mounted) {
        setState(() => _detail = detail);
      }
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() => _error = failure.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Terjadi kesalahan. Coba lagi.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _complete(CoachingFollowup followup) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(p3RecordRepositoryProvider)
          .completeFollowup(followup.id);
      widget.onChanged();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Follow-up diselesaikan.')),
        );
      }
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() => _error = failure.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Terjadi kesalahan. Coba lagi.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = _detail ?? widget.record;
    final employees = ref.watch(p3EmployeesProvider).value ?? const {};
    final units = ref.watch(organizationUnitsProvider).value ?? const {};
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
                    record.coachingNo.isEmpty ? 'Coaching' : record.coachingNo,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                if (widget.canUpdate)
                  TextButton.icon(
                    key: const Key('coaching-detail-edit'),
                    onPressed: widget.onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Ubah'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Coach: ${employees[record.coachEmployeeId] ?? record.coachEmployeeId}'),
            Text(
              'Unit: ${record.organizationUnitId == null ? '—' : (units[record.organizationUnitId!] ?? record.organizationUnitId!)}',
            ),
            if (record.coachedAt != null)
              Text('Tanggal: ${formatDate(record.coachedAt!)}'),
            if (record.coachingType != null && record.coachingType!.isNotEmpty)
              Text('Jenis: ${record.coachingType}'),
            if (record.topic != null && record.topic!.isNotEmpty)
              Text('Topik: ${record.topic}'),
            if (record.notes != null && record.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(record.notes!),
            ],
            const SizedBox(height: 12),
            if (_loading)
              const LinearProgressIndicator()
            else if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: AimsColors.nonComply),
              ),
            const Text(
              'Follow-up',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            if (!_loading &&
                _error == null &&
                record.followups.isEmpty)
              const Text(
                'Belum ada follow-up.',
                style: TextStyle(fontSize: 13, color: AimsColors.muted),
              ),
            for (final followup in record.followups)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(followup.description),
                          Text(
                            [
                              followup.isOpen ? 'Terbuka' : 'Selesai',
                              if (followup.dueDate != null)
                                'Jatuh tempo ${formatDate(followup.dueDate!)}',
                            ].join(' · '),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AimsColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.canUpdate && followup.isOpen)
                      TextButton(
                        key: Key('coaching-followup-complete-${followup.id}'),
                        onPressed: _busy ? null : () => _complete(followup),
                        child: const Text('Tandai selesai'),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
