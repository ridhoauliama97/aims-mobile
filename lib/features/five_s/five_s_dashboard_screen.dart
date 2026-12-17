import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/module_dashboard.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

const _statusLabels = <String, String>{
  'planned': 'Direncanakan',
  'scheduled': 'Terjadwal',
  'in_progress': 'Berjalan',
  'assessment': 'Penilaian',
  'score_calculation': 'Perhitungan skor',
  'completed': 'Selesai',
  'gap_evaluated': 'Evaluasi gap',
  'cancelled': 'Dibatalkan',
};

const _statusOrder = [
  'planned',
  'scheduled',
  'in_progress',
  'assessment',
  'score_calculation',
  'completed',
  'gap_evaluated',
  'cancelled',
];

const _domainLabels = <(String, String)>[
  ('SORT', 'Sort'),
  ('SET_IN_ORDER', 'Set in Order'),
  ('SHINE', 'Shine'),
  ('STANDARDIZE', 'Standardize'),
  ('SUSTAIN', 'Sustain'),
];

String _score(double? value) => value == null ? '—' : value.toStringAsFixed(1);

class FiveSDashboardScreen extends ConsumerStatefulWidget {
  const FiveSDashboardScreen({super.key});

  @override
  ConsumerState<FiveSDashboardScreen> createState() =>
      _FiveSDashboardScreenState();
}

class _FiveSDashboardScreenState extends ConsumerState<FiveSDashboardScreen> {
  int _year = DateTime.now().year;
  bool _calculating = false;

  Future<void> _calculateRanking() async {
    if (_calculating) {
      return;
    }
    setState(() => _calculating = true);
    try {
      final count = await ref
          .read(moduleDashboardRepositoryProvider)
          .calculateFiveSRanking(
            periodStart: '$_year-01-01',
            periodEnd: '$_year-12-31',
          );
      ref.invalidate(fiveSDashboardProvider(_year));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ranking dihitung untuk $count area.')),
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
            content: Text('Gagal menghitung ranking.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _calculating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    final canRead =
        profile == null || can(profile, 'five_s_dashboard:read');
    if (!canRead) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dashboard 5S')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses dashboard 5S.'),
        ),
      );
    }
    final canCalculateRanking =
        profile != null && can(profile, 'five_s_rankings:create');
    final value = ref.watch(fiveSDashboardProvider(_year));
    final previousValue = ref.watch(fiveSDashboardProvider(_year - 1));
    final areas = ref.watch(fiveSAreasProvider).value ?? const [];
    final areaLabels = {for (final area in areas) area.id: area.label};
    final currentYear = DateTime.now().year;
    final years = [for (var year = currentYear; year >= currentYear - 4; year--) year];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard 5S'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(fiveSDashboardProvider(_year)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<FiveSDashboard>(
        value: value,
        onRetry: () => ref.invalidate(fiveSDashboardProvider(_year)),
        builder: (data) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(fiveSDashboardProvider(_year));
              try {
                await ref.read(fiveSDashboardProvider(_year).future);
              } catch (_) {
                // The error state is rendered by AsyncView.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Row(
                  children: [
                    const Text('Tahun'),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      key: const Key('five-s-dashboard-year'),
                      value: _year,
                      items: [
                        for (final year in years)
                          DropdownMenuItem(
                            value: year,
                            child: Text('$year'),
                          ),
                      ],
                      onChanged: (year) {
                        if (year != null) {
                          setState(() => _year = year);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (data.periodStart.isNotEmpty || data.periodEnd.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'Periode ${data.periodStart} – ${data.periodEnd}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                MetricGrid(
                  items: [
                    DashboardMetric(
                      label: 'Penilaian selesai',
                      value: '${data.completedAssessments}',
                    ),
                    DashboardMetric(
                      label: 'Rata-rata skor',
                      value: _score(data.averageTotalScore),
                    ),
                    DashboardMetric(
                      label: 'Temuan gap terbuka',
                      value: '${data.gapFindings.open}',
                    ),
                    DashboardMetric(
                      label: 'Total temuan gap',
                      value: '${data.gapFindings.total}',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DashboardSection(
                  title: 'Tren vs tahun lalu',
                  child: previousValue.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => const Text(
                      'Data tahun lalu tidak tersedia.',
                      style: TextStyle(fontSize: 13, color: AimsColors.muted),
                    ),
                    data: (prev) {
                      final currentAvg = data.averageTotalScore;
                      final prevAvg = prev.averageTotalScore;
                      final scoreDelta = currentAvg == null || prevAvg == null
                          ? ''
                          : ' (${currentAvg - prevAvg >= 0 ? '+' : ''}${(currentAvg - prevAvg).toStringAsFixed(1)})';
                      final countDelta = data.completedAssessments - prev.completedAssessments;
                      final gapDelta = data.gapFindings.open - prev.gapFindings.open;
                      return DashboardKeyValueList(
                        rows: [
                          (
                            label: 'Rata-rata skor',
                            value:
                                '${_score(currentAvg)} vs ${_score(prevAvg)}$scoreDelta',
                          ),
                          (
                            label: 'Penilaian selesai',
                            value:
                                '${data.completedAssessments} vs ${prev.completedAssessments} (${countDelta >= 0 ? '+' : ''}$countDelta)',
                          ),
                          (
                            label: 'Gap terbuka',
                            value:
                                '${data.gapFindings.open} vs ${prev.gapFindings.open} (${gapDelta >= 0 ? '+' : ''}$gapDelta)',
                          ),
                        ],
                      );
                    },
                  ),
                ),
                DashboardSection(
                  title: 'Status jadwal',
                  child: DashboardStatusCounts(
                    counts: data.schedulesByStatus,
                    labels: _statusLabels,
                    order: _statusOrder,
                    emptyText: 'Belum ada jadwal pada periode ini.',
                  ),
                ),
                DashboardSection(
                  title: 'Skor rata-rata domain',
                  child: DashboardKeyValueList(
                    rows: [
                      for (final (code, label) in _domainLabels)
                        (
                          label: label,
                          value: _score(data.averageDomainScores[code]),
                        ),
                    ],
                  ),
                ),
                DashboardSection(
                  title: 'Temuan gap',
                  child: DashboardKeyValueList(
                    rows: [
                      (label: 'Total', value: '${data.gapFindings.total}'),
                      (label: 'Terbuka', value: '${data.gapFindings.open}'),
                      (label: 'Selesai', value: '${data.gapFindings.closed}'),
                    ],
                  ),
                ),
                DashboardSection(
                  title: 'Ranking area',
                  trailing: canCalculateRanking
                      ? TextButton(
                          key: const Key('five-s-calculate-ranking'),
                          onPressed: _calculating ? null : _calculateRanking,
                          child: const Text('Hitung ranking'),
                        )
                      : null,
                  child: data.ranking.isEmpty
                      ? const Text(
                          'Belum ada ranking yang dihitung untuk periode ini.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : Column(
                          children: [
                            for (var index = 0;
                                index < data.ranking.length;
                                index++) ...[
                              if (index > 0) const Divider(height: 18),
                              Row(
                                children: [
                                  SizedBox(
                                    width: 34,
                                    child: Text(
                                      '#${data.ranking[index].rankNo}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      areaLabels[data
                                              .ranking[index]
                                              .fiveSAreaId] ??
                                          'Area ${data.ranking[index].rankNo}',
                                    ),
                                  ),
                                  Text(
                                    _score(data.ranking[index].score),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                ),
                DashboardSection(
                  title: 'Jadwal belum selesai',
                  child: data.upcomingSchedules.isEmpty
                      ? const Text(
                          'Tidak ada jadwal aktif.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : Column(
                          children: [
                            for (final schedule in data.upcomingSchedules)
                              InkWell(
                                key: Key('five-s-dashboard-schedule-${schedule.id}'),
                                onTap: () async {
                                  await context.push(
                                    '/five-s/schedules/${schedule.id}',
                                  );
                                  ref.invalidate(fiveSDashboardProvider(_year));
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              schedule.title ??
                                                  areaLabels[schedule
                                                      .fiveSAreaId] ??
                                                  'Patroli 5S',
                                              style: Theme.of(
                                                context,
                                              ).textTheme.bodyMedium,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              [
                                                areaLabels[schedule.fiveSAreaId],
                                                schedule.scheduledStart == null
                                                    ? 'Jadwal belum ditetapkan'
                                                    : formatDate(
                                                        schedule.scheduledStart!,
                                                      ),
                                                if (schedule.isOverdue)
                                                  'Terlambat',
                                              ]
                                                  .whereType<String>()
                                                  .join(' · '),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AimsColors.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      StatusBadge(status: schedule.status),
                                    ],
                                  ),
                                ),
                              ),
                          ],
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
