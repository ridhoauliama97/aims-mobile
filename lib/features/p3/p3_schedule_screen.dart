import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/p3_schedule.dart';
import '../collaboration/comments_section.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'p3_schedule_controller.dart';

class P3ScheduleScreen extends ConsumerStatefulWidget {
  const P3ScheduleScreen({super.key, required this.scheduleId});

  final String scheduleId;

  @override
  ConsumerState<P3ScheduleScreen> createState() => _P3ScheduleScreenState();
}

class _P3ScheduleScreenState extends ConsumerState<P3ScheduleScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref
          .read(p3ScheduleControllerProvider(widget.scheduleId).notifier)
          .refresh();
      await ref.read(syncControllerProvider.notifier).syncNow();
    });
  }

  Future<void> _start() async {
    final id = await ref
        .read(p3ScheduleControllerProvider(widget.scheduleId).notifier)
        .start();
    if (id != null && mounted) {
      await context.push('/p3/assessments/$id');
      if (mounted) {
        await ref
            .read(p3ScheduleControllerProvider(widget.scheduleId).notifier)
            .refresh();
      }
    }
  }

  Future<void> _schedule() async {
    final ok = await ref
        .read(p3ScheduleControllerProvider(widget.scheduleId).notifier)
        .scheduleNow();
    if (!mounted) {
      return;
    }
    final failure = ref
        .read(p3ScheduleControllerProvider(widget.scheduleId))
        .value
        ?.transitionError;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Jadwal P3 dijadwalkan.' : (failure?.message ?? 'Jadwal P3 gagal dijadwalkan.'),
        ),
      ),
    );
  }

  Future<void> _verify() async {
    final result = await showDialog<({String summary, String result})>(
      context: context,
      builder: (context) => const _P3VerifyDialog(),
    );
    if (result == null || !mounted) {
      return;
    }
    final ok = await ref
        .read(p3ScheduleControllerProvider(widget.scheduleId).notifier)
        .verify(
          verificationSummary: result.summary,
          effectivenessResult: result.result,
        );
    _report(ok, 'Penilaian P3 diselesaikan.');
  }

  Future<void> _reject() async {
    final comment = await showDialog<String>(
      context: context,
      builder: (context) => const _P3RejectDialog(),
    );
    if (comment == null || !mounted) {
      return;
    }
    final ok = await ref
        .read(p3ScheduleControllerProvider(widget.scheduleId).notifier)
        .reject(comment: comment);
    _report(ok, 'Penilaian P3 ditolak dan dikembalikan.');
  }

  void _report(bool ok, String successMessage) {
    if (!mounted) {
      return;
    }
    final failure = ref
        .read(p3ScheduleControllerProvider(widget.scheduleId))
        .value
        ?.transitionError;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? successMessage : (failure?.message ?? 'Aksi P3 gagal.')),
      ),
    );
  }

  Future<void> _refreshSchedule() async {
    await ref
        .read(p3ScheduleControllerProvider(widget.scheduleId).notifier)
        .refresh();
  }

  Future<void> _openRecurrenceSheet(
    P3ScheduleDetail schedule,
    P3ScheduleRecurrence? existing,
  ) async {
    final result = await showModalBottomSheet<
      ({String rule, DateTime startsOn, DateTime? endsOn})
    >(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AimsColors.paper,
      builder: (context) => _P3RecurrenceSheet(
        existing: existing,
        defaultStart: schedule.summary.scheduledStart ?? DateTime.now(),
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    try {
      final repo = ref.read(p3RecordRepositoryProvider);
      if (existing == null) {
        final payload = <String, dynamic>{
          'p3_schedule_id': widget.scheduleId,
          'recurrence_rule': result.rule,
          'starts_on': _isoDate(result.startsOn),
          'timezone': 'Asia/Jakarta',
        };
        if (result.endsOn != null) {
          payload['ends_on'] = _isoDate(result.endsOn!);
        }
        await repo.createRecurrence(payload);
      } else {
        await repo.updateRecurrence(existing.id, {
          'recurrence_rule': result.rule,
          'starts_on': _isoDate(result.startsOn),
          'ends_on': result.endsOn == null ? null : _isoDate(result.endsOn!),
          'timezone': existing.timezone,
        });
      }
      await _refreshSchedule();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jadwal berulang disimpan.')),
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
            content: Text('Gagal menyimpan jadwal berulang.'),
          ),
        );
      }
    }
  }

  Future<void> _deleteRecurrence(P3ScheduleRecurrence recurrence) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus jadwal berulang?'),
        content: Text(recurrence.recurrenceRule),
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
    if (confirmed != true || !mounted) {
      return;
    }
    try {
      await ref
          .read(p3RecordRepositoryProvider)
          .deleteRecurrence(recurrence.id);
      await _refreshSchedule();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jadwal berulang dihapus.')),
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
    }
  }

  Future<void> _generateSchedule(P3ScheduleDetail schedule) async {
    if (schedule.recurrences.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Atur jadwal berulang terlebih dahulu.')),
      );
      return;
    }
    final now = DateTime.now();
    final until = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 30)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (until == null || !mounted) {
      return;
    }
    try {
      final result = await ref
          .read(p3RecordRepositoryProvider)
          .generateSchedule(widget.scheduleId, _isoDate(until));
      await _refreshSchedule();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${result.generated} jadwal dibuat, ${result.skipped} dilewati.',
            ),
          ),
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
            content: Text('Gagal membuat jadwal berulang.'),
          ),
        );
      }
    }
  }

  String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(
      p3ScheduleControllerProvider(widget.scheduleId),
    );
    final online = ref.watch(connectivityOnlineProvider).value ?? true;
    final employees = ref.watch(p3EmployeesProvider).value ?? const {};
    final profile = ref.watch(currentUserProfileProvider);
    final canCreateSchedule =
        profile != null && can(profile, 'p3_schedules:create');
    final canUpdateSchedule =
        profile != null && can(profile, 'p3_schedules:update');

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Jadwal P3')),
      body: AsyncView<P3ScheduleState>(
        value: value,
        onRetry: () => ref
            .read(p3ScheduleControllerProvider(widget.scheduleId).notifier)
            .refresh(),
        builder: (state) {
          final schedule = state.schedule;
          final summary = schedule.summary;
          final leader = employees[summary.leaderEmployeeId];
          final date = summary.scheduledStart == null
              ? 'Jadwal belum ditetapkan'
              : formatDate(summary.scheduledStart!);
          final offline = !online;
          final canStart = state.canStart && schedule.assessment == null;
          final canVerify = state.canBeginVerification || state.canVerify;

          return Column(
            children: [
              const SyncBanner(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  leader ??
                                      schedule.assessment?.assessmentNo ??
                                      'Penilaian P3',
                                  style: Theme.of(context).textTheme.labelSmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusBadge(status: summary.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            summary.title ?? 'Penilaian P3',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.event_outlined,
                                size: 16,
                                color: AimsColors.muted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                date,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoBlock(
                            label: 'Tujuan assessment',
                            value: schedule.assessmentObjective,
                          ),
                          const Divider(height: 20),
                          _InfoBlock(
                            label: 'Kriteria keberhasilan',
                            value: schedule.successCriteria,
                          ),
                          const Divider(height: 20),
                          _InfoBlock(
                            label: 'Ekspektasi bukti',
                            value: schedule.evidenceExpectation,
                          ),
                          const Divider(height: 20),
                          _InfoBlock(
                            label: 'Konteks risiko',
                            value: schedule.riskContext,
                          ),
                          if (schedule.confidentialityLevel != null &&
                              schedule.confidentialityLevel!.trim().isNotEmpty) ...[
                            const Divider(height: 20),
                            _InfoBlock(
                              label: 'Tingkat kerahasiaan',
                              value: schedule.confidentialityLevel,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (schedule.assessment != null) ...[
                      const SizedBox(height: 12),
                      _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Assessment ${schedule.assessment!.assessmentNo ?? '-'}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                                StatusBadge(
                                  status: schedule.assessment!.status,
                                ),
                              ],
                            ),
                            if (schedule.assessment!.totalScore != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Skor total ${_formatNumber(schedule.assessment!.totalScore!)}',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.bodySmall,
                                ),
                              ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await context.push(
                                  '/p3/assessments/${schedule.assessment!.id}',
                                );
                                if (mounted) {
                                  await ref
                                      .read(
                                        p3ScheduleControllerProvider(
                                          widget.scheduleId,
                                        ).notifier,
                                      )
                                      .refresh();
                                }
                              },
                              icon: const Icon(
                                Icons.assignment_outlined,
                                size: 18,
                              ),
                              label: const Text('Buka Penilaian'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Jadwal berulang (LSW)',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          if (schedule.recurrences.isEmpty)
                            const Text(
                              'Belum diatur. Atur pola berulang untuk membuat jadwal LSW berikutnya.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AimsColors.muted,
                              ),
                            )
                          else ...[
                            for (final recurrence in schedule.recurrences)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            recurrence.recurrenceRule,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            [
                                              if (recurrence.startsOn != null)
                                                'Mulai ${formatDate(recurrence.startsOn!)}',
                                              if (recurrence.endsOn != null)
                                                's.d. ${formatDate(recurrence.endsOn!)}',
                                              recurrence.timezone,
                                            ].join(' · '),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AimsColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (canUpdateSchedule)
                                      IconButton(
                                        tooltip: 'Ubah pola',
                                        onPressed: () => _openRecurrenceSheet(
                                          schedule,
                                          recurrence,
                                        ),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                        ),
                                      ),
                                    if (canCreateSchedule)
                                      IconButton(
                                        tooltip: 'Hapus pola',
                                        onPressed: () =>
                                            _deleteRecurrence(recurrence),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 18,
                                          color: AimsColors.nonComply,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            if (schedule.generatedCount > 0)
                              Text(
                                '${schedule.generatedCount} jadwal sudah dibuat dari pola ini.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AimsColors.muted,
                                ),
                              ),
                          ],
                          if (canCreateSchedule &&
                              schedule.recurrences.isEmpty)
                            OutlinedButton.icon(
                              key: const Key('p3-add-recurrence'),
                              onPressed: () =>
                                  _openRecurrenceSheet(schedule, null),
                              icon: const Icon(Icons.repeat),
                              label: const Text('Atur jadwal berulang'),
                            ),
                          if (canCreateSchedule &&
                              schedule.recurrences.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            FilledButton.tonalIcon(
                              key: const Key('p3-generate-schedule'),
                              onPressed: () => _generateSchedule(schedule),
                              icon: const Icon(Icons.event_repeat),
                              label: const Text('Generate jadwal'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (state.refreshError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        state.refreshError!.message,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AimsColors.nonComply,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    CommentsSection(
                      entityType: 'p3_schedule',
                      entityId: widget.scheduleId,
                    ),
                  ],
                ),
              ),
              if (canStart ||
                  canVerify ||
                  state.canReject ||
                  schedule.assessment == null)
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    decoration: const BoxDecoration(
                      color: AimsColors.surface,
                      border: Border(
                        top: BorderSide(color: AimsColors.border),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (state.canSchedule)
                          FilledButton(
                            onPressed: offline || state.transitioning
                                ? null
                                : _schedule,
                            child: state.transitioning
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Jadwalkan'),
                          )
                        else if (canStart)
                          FilledButton(
                            onPressed: offline || state.starting
                                ? null
                                : _start,
                            child: state.starting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Mulai Penilaian'),
                          )
                        else if (canVerify)
                          Row(
                            children: [
                              if (state.canReject) ...[
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed:
                                        offline || state.transitioning
                                        ? null
                                        : _reject,
                                    child: const Text('Tolak'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: FilledButton(
                                  onPressed: offline || state.transitioning
                                      ? null
                                      : _verify,
                                  child: state.transitioning
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text('Selesaikan'),
                                ),
                              ),
                            ],
                          )
                        else if (state.canReject)
                          OutlinedButton(
                            onPressed: offline || state.transitioning
                                ? null
                                : _reject,
                            child: const Text('Tolak'),
                          )
                        else
                          Text(
                            statusLabel(summary.status),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AimsColors.muted,
                            ),
                          ),
                        if (offline &&
                            (state.canSchedule ||
                                canStart ||
                                canVerify ||
                                state.canReject))
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              'Butuh koneksi untuk melanjutkan.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AimsColors.pending,
                              ),
                            ),
                          ),
                        if (state.startError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              state.startError!.message,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AimsColors.nonComply,
                              ),
                            ),
                          ),
                        if (state.transitionError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              state.transitionError!.message,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AimsColors.nonComply,
                              ),
                            ),
                          ),
                        if (state.startedUnknown)
                          TextButton(
                            onPressed: () => ref
                                .read(
                                  p3ScheduleControllerProvider(
                                    widget.scheduleId,
                                  ).notifier,
                                )
                                .refresh(),
                            child: const Text('Muat ulang detail'),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _P3RecurrenceSheet extends StatefulWidget {
  const _P3RecurrenceSheet({required this.existing, required this.defaultStart});

  final P3ScheduleRecurrence? existing;
  final DateTime defaultStart;

  @override
  State<_P3RecurrenceSheet> createState() => _P3RecurrenceSheetState();
}

class _P3RecurrenceSheetState extends State<_P3RecurrenceSheet> {
  static const _frequencies = ['DAILY', 'WEEKLY', 'MONTHLY'];
  String _frequency = 'WEEKLY';
  late final TextEditingController _interval;
  late DateTime _startsOn;
  DateTime? _endsOn;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null && existing.recurrenceRule.contains('FREQ=')) {
      for (final part in existing.recurrenceRule.split(';')) {
        final segments = part.split('=');
        if (segments.length == 2 && segments[0].trim().toUpperCase() == 'FREQ') {
          final value = segments[1].trim().toUpperCase();
          if (_frequencies.contains(value)) {
            _frequency = value;
          }
        }
      }
    }
    var intervalText = '1';
    if (existing != null && existing.recurrenceRule.contains('INTERVAL=')) {
      for (final part in existing.recurrenceRule.split(';')) {
        final segments = part.split('=');
        if (segments.length == 2 &&
            segments[0].trim().toUpperCase() == 'INTERVAL') {
          intervalText = segments[1].trim();
        }
      }
    }
    _interval = TextEditingController(text: intervalText);
    final start = existing?.startsOn ?? widget.defaultStart;
    _startsOn = DateTime(start.year, start.month, start.day);
    _endsOn = existing?.endsOn;
  }

  @override
  void dispose() {
    _interval.dispose();
    super.dispose();
  }

  Future<void> _pickEnd() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _endsOn ?? _startsOn.add(const Duration(days: 90)),
      firstDate: _startsOn,
      lastDate: DateTime(now.year + 3, 12, 31),
    );
    if (date != null && mounted) {
      setState(() => _endsOn = date);
    }
  }

  void _submit() {
    final interval = int.tryParse(_interval.text.trim());
    if (interval == null || interval < 1) {
      setState(() => _error = 'Interval harus bilangan bulat ≥ 1.');
      return;
    }
    Navigator.of(context).pop((
      rule: 'FREQ=$_frequency;INTERVAL=$interval',
      startsOn: _startsOn,
      endsOn: _endsOn,
    ));
  }

  @override
  Widget build(BuildContext context) {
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
                'Jadwal berulang',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('p3-recurrence-frequency'),
                initialValue: _frequency,
                decoration: const InputDecoration(labelText: 'Frekuensi'),
                items: const [
                  DropdownMenuItem(value: 'DAILY', child: Text('Harian')),
                  DropdownMenuItem(value: 'WEEKLY', child: Text('Mingguan')),
                  DropdownMenuItem(value: 'MONTHLY', child: Text('Bulanan')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _frequency = value);
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('p3-recurrence-interval'),
                controller: _interval,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Interval (setiap berapa periode)',
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Mulai: ${formatDate(_startsOn)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _endsOn == null
                          ? 'Berakhir: tanpa batas'
                          : 'Berakhir: ${formatDate(_endsOn!)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  if (_endsOn != null)
                    TextButton(
                      onPressed: () => setState(() => _endsOn = null),
                      child: const Text('Hapus batas'),
                    ),
                  TextButton(
                    key: const Key('p3-recurrence-end'),
                    onPressed: _pickEnd,
                    child: const Text('Pilih tanggal'),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AimsColors.nonComply,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('p3-recurrence-submit'),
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

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AimsColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AimsColors.border),
      ),
      child: child,
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(
          value == null || value!.trim().isEmpty ? '-' : value!,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _P3VerifyDialog extends StatefulWidget {
  const _P3VerifyDialog();

  @override
  State<_P3VerifyDialog> createState() => _P3VerifyDialogState();
}

class _P3VerifyDialogState extends State<_P3VerifyDialog> {
  final _summary = TextEditingController();
  String _result = 'effective';
  String? _error;

  @override
  void dispose() {
    _summary.dispose();
    super.dispose();
  }

  void _submit() {
    final summary = _summary.text.trim();
    if (summary.length < 20) {
      setState(
        () => _error = 'Ringkasan verifikasi minimal 20 karakter.',
      );
      return;
    }
    Navigator.of(context).pop((summary: summary, result: _result));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Selesaikan Penilaian P3'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Isi ringkasan verifikasi dan hasil efektivitas penilaian.',
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('p3-verification-summary'),
              controller: _summary,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Ringkasan verifikasi',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _result,
              decoration: const InputDecoration(labelText: 'Hasil efektivitas'),
              items: const [
                DropdownMenuItem(value: 'effective', child: Text('Efektif')),
                DropdownMenuItem(
                  value: 'partially_effective',
                  child: Text('Cukup efektif'),
                ),
                DropdownMenuItem(
                  value: 'ineffective',
                  child: Text('Tidak efektif'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _result = value);
                }
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Selesaikan')),
      ],
    );
  }
}

class _P3RejectDialog extends StatefulWidget {
  const _P3RejectDialog();

  @override
  State<_P3RejectDialog> createState() => _P3RejectDialogState();
}

class _P3RejectDialogState extends State<_P3RejectDialog> {
  final _comment = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _submit() {
    final comment = _comment.text.trim();
    if (comment.isEmpty) {
      setState(() => _error = 'Komentar wajib diisi.');
      return;
    }
    Navigator.of(context).pop(comment);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tolak penilaian P3'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Penilaian akan dikembalikan ke assessor untuk diperbaiki.'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('p3-reject-comment'),
            controller: _comment,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Komentar',
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Tolak')),
      ],
    );
  }
}

String _formatNumber(double value) {
  return value == value.truncateToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
}
