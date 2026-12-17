import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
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

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(
      p3ScheduleControllerProvider(widget.scheduleId),
    );
    final online = ref.watch(connectivityOnlineProvider).value ?? true;
    final employees = ref.watch(p3EmployeesProvider).value ?? const {};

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
