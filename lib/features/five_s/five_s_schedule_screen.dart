import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
import '../session/session_controller.dart';
import '../sync/sync_banner.dart';
import '../sync/sync_controller.dart';
import 'five_s_schedule_controller.dart';

class FiveSScheduleScreen extends ConsumerStatefulWidget {
  const FiveSScheduleScreen({super.key, required this.scheduleId});

  final String scheduleId;

  @override
  ConsumerState<FiveSScheduleScreen> createState() =>
      _FiveSScheduleScreenState();
}

class _FiveSScheduleScreenState extends ConsumerState<FiveSScheduleScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref
          .read(fiveSScheduleControllerProvider(widget.scheduleId).notifier)
          .refresh();
      await ref.read(syncControllerProvider.notifier).syncNow();
    });
  }

  Future<void> _start() async {
    final id = await ref
        .read(fiveSScheduleControllerProvider(widget.scheduleId).notifier)
        .start();
    if (id != null && mounted) {
      await context.push('/five-s/assessments/$id');
      if (mounted) {
        await ref
            .read(fiveSScheduleControllerProvider(widget.scheduleId).notifier)
            .refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(
      fiveSScheduleControllerProvider(widget.scheduleId),
    );
    final session = ref.watch(sessionControllerProvider);
    final areas = ref.watch(fiveSAreasProvider).value ?? const [];
    final areaLabels = {
      for (final area in areas) area.id: area.label,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Jadwal 5S')),
      body: AsyncView<FiveSScheduleState>(
        value: value,
        onRetry: () => ref
            .read(fiveSScheduleControllerProvider(widget.scheduleId).notifier)
            .refresh(),
        builder: (state) {
          final schedule = state.schedule;
          final summary = schedule.summary;
          final areaLabel =
              areaLabels[summary.fiveSAreaId] ??
              summary.title ??
              'Patroli 5S';
          final date = summary.scheduledStart == null
              ? 'Jadwal belum ditetapkan'
              : formatDate(summary.scheduledStart!);
          final offline =
              session is SessionAuthenticated && session.offline;
          final canStart =
              state.canStart && schedule.assessment == null;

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
                                  areaLabel,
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
                            summary.title ?? 'Patroli 5S',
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
                    if (schedule.patrol != null ||
                        schedule.assessment != null) ...[
                      const SizedBox(height: 12),
                      _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (schedule.patrol != null) ...[
                              Text(
                                'Patroli ${schedule.patrol!.patrolNo ?? '-'}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (schedule.patrol!.patrolledAt != null)
                                Text(
                                  formatDate(schedule.patrol!.patrolledAt!),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                            if (schedule.patrol != null &&
                                schedule.assessment != null)
                              const Divider(height: 20),
                            if (schedule.assessment != null) ...[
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
                                    'Skor total ${schedule.assessment!.totalScore}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () => context.push(
                                  '/five-s/assessments/${schedule.assessment!.id}',
                                ),
                                icon: const Icon(
                                  Icons.assignment_outlined,
                                  size: 18,
                                ),
                                label: const Text('Buka Penilaian'),
                              ),
                            ],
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
              if (canStart || schedule.assessment == null)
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
                        if (canStart)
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
                                : const Text('Mulai Patroli'),
                          )
                        else
                          Text(
                            statusLabel(schedule.summary.status),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AimsColors.muted,
                            ),
                          ),
                        if (offline)
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              'Butuh koneksi untuk memulai patroli.',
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
