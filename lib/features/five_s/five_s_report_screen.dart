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
import '../../data/models/finding.dart';
import '../../data/models/five_s_assessment.dart';
import '../../data/models/five_s_report.dart';
import '../../data/models/five_s_schedule.dart';
import '../../data/models/module_dashboard.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

const _fiveSStatusLabels = <String, String>{
  'planned': 'Direncanakan',
  'scheduled': 'Terjadwal',
  'in_progress': 'Berjalan',
  'assessment': 'Penilaian',
  'score_calculation': 'Perhitungan skor',
  'completed': 'Selesai',
  'gap_evaluated': 'Evaluasi gap',
  'cancelled': 'Dibatalkan',
};

const _fiveSStatusOrder = [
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

final fiveSReportSchedulesProvider =
    FutureProvider.autoDispose<List<FiveSScheduleSummary>>((ref) async {
      final api = ref.watch(fiveSApiProvider);
      final items = <FiveSScheduleSummary>[];
      var page = 1;
      while (page <= 20) {
        final result = await mapDioFailure(
          () => api.listSchedules(page: page, pageSize: 50),
        );
        items.addAll(result.items);
        if (items.length >= result.total || result.items.isEmpty) {
          break;
        }
        page += 1;
      }
      return List.unmodifiable(items);
    });

final fiveSGapFindingsProvider = FutureProvider.autoDispose<List<Finding>>((
  ref,
) async {
  final repository = ref.watch(findingRepositoryProvider);
  final items = <Finding>[];
  var page = 1;
  while (page <= 20) {
    final result = await repository.list(
      page: page,
      pageSize: 50,
      sourceModule: '5s',
    );
    items.addAll(result.items);
    if (items.length >= result.total || result.items.isEmpty) {
      break;
    }
    page += 1;
  }
  return List.unmodifiable(items);
});

final fiveSRepeatIssuesProvider =
    FutureProvider.autoDispose<List<FiveSRepeatIssue>>((ref) async {
      final api = ref.watch(fiveSApiProvider);
      final schedules = await ref.watch(fiveSReportSchedulesProvider.future);
      final assessments = <FiveSAssessment>[];
      for (final schedule in schedules
          .where(
            (item) =>
                item.status == 'completed' ||
                item.status == 'gap_evaluated' ||
                item.status == 'score_calculation',
          )
          .take(20)) {
        try {
          final detail = await api.detail(schedule.id);
          final assessmentId = detail.assessment?.id;
          if (assessmentId == null) {
            continue;
          }
          assessments.add(await api.assessment(assessmentId));
        } catch (_) {
          // Skip an assessment that cannot be loaded; others still count.
        }
      }
      return findFiveSRepeatIssues(assessments);
    });

class FiveSReportScreen extends ConsumerStatefulWidget {
  const FiveSReportScreen({super.key});

  @override
  ConsumerState<FiveSReportScreen> createState() => _FiveSReportScreenState();
}

class _FiveSReportScreenState extends ConsumerState<FiveSReportScreen> {
  int _year = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    if (profile != null && !can(profile, 'five_s_dashboard:read')) {
      return Scaffold(
        appBar: AppBar(title: const Text('Laporan 5S')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses laporan 5S.'),
        ),
      );
    }
    final dashboardValue = ref.watch(fiveSDashboardProvider(_year));
    final schedulesValue = ref.watch(fiveSReportSchedulesProvider);
    final findingsValue = ref.watch(fiveSGapFindingsProvider);
    final repeatValue = ref.watch(fiveSRepeatIssuesProvider);
    final areas = ref.watch(fiveSAreasProvider).value ?? const [];
    final areaLabels = {for (final area in areas) area.id: area.label};
    final currentYear = DateTime.now().year;
    final years = [
      for (var year = currentYear; year >= currentYear - 4; year--) year,
    ];

    Future<void> refresh() async {
      ref.invalidate(fiveSDashboardProvider(_year));
      ref.invalidate(fiveSReportSchedulesProvider);
      ref.invalidate(fiveSGapFindingsProvider);
      ref.invalidate(fiveSRepeatIssuesProvider);
      try {
        await Future.wait([
          ref.read(fiveSDashboardProvider(_year).future),
          ref.read(fiveSReportSchedulesProvider.future),
          ref.read(fiveSGapFindingsProvider.future),
          ref.read(fiveSRepeatIssuesProvider.future),
        ]);
      } catch (_) {
        // Error states are rendered per section.
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan 5S'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<FiveSDashboard>(
        value: dashboardValue,
        onRetry: () => ref.invalidate(fiveSDashboardProvider(_year)),
        builder: (data) {
          final findings = findingsValue.value ?? const <Finding>[];
          final today = DateTime.now();
          final todayDay = DateTime(today.year, today.month, today.day);
          final openFindings = findings
              .where(
                (finding) =>
                    finding.status != 'closed' &&
                    finding.status != 'cancelled',
              )
              .toList(growable: false);
          final overdueFindings = openFindings
              .where(
                (finding) =>
                    finding.dueDate != null &&
                    DateTime(
                      finding.dueDate!.year,
                      finding.dueDate!.month,
                      finding.dueDate!.day,
                    ).isBefore(todayDay),
              )
              .toList(growable: false);
          final closedFindings = findings
              .where((finding) => finding.status == 'closed')
              .length;
          final yearSchedules = (schedulesValue.value ?? const [])
              .where(
                (schedule) =>
                    schedule.scheduledStart == null ||
                    schedule.scheduledStart!.year == _year,
              )
              .toList(growable: false);
          final repeats = repeatValue.value ?? const <FiveSRepeatIssue>[];
          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Row(
                  children: [
                    const Text('Tahun'),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      key: const Key('five-s-report-year'),
                      value: _year,
                      items: [
                        for (final year in years)
                          DropdownMenuItem(value: year, child: Text('$year')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _year = value);
                        }
                      },
                    ),
                  ],
                ),
                if (data.periodStart.isNotEmpty || data.periodEnd.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 10),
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
                      label: 'Gap terbuka',
                      value: '${openFindings.length}',
                      hint: '${overdueFindings.length} terlambat',
                    ),
                    DashboardMetric(
                      label: 'Repeat issue',
                      value: repeatValue.isLoading ? '…' : '${repeats.length}',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DashboardSection(
                  title: 'Status jadwal & penilaian',
                  child: DashboardStatusCounts(
                    counts: data.schedulesByStatus,
                    labels: _fiveSStatusLabels,
                    order: _fiveSStatusOrder,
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
                  title: 'Ranking area',
                  child: data.ranking.isEmpty
                      ? const Text(
                          'Belum ada ranking yang dihitung untuk periode ini.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : DashboardKeyValueList(
                          rows: [
                            for (final item in data.ranking)
                              (
                                label:
                                    '#${item.rankNo} ${areaLabels[item.fiveSAreaId] ?? 'Area ${item.rankNo}'}',
                                value: _score(item.score),
                              ),
                          ],
                        ),
                ),
                DashboardSection(
                  title: 'Jadwal 5S',
                  child: schedulesValue.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => _SectionError(
                      message: error is AppFailure
                          ? error.message
                          : 'Gagal memuat jadwal 5S.',
                      onRetry: () =>
                          ref.invalidate(fiveSReportSchedulesProvider),
                    ),
                    data: (_) => yearSchedules.isEmpty
                        ? const Text(
                            'Belum ada jadwal 5S pada tahun ini.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AimsColors.muted,
                            ),
                          )
                        : Column(
                            children: [
                              for (final schedule in yearSchedules)
                                InkWell(
                                  key: Key(
                                    'five-s-report-schedule-${schedule.id}',
                                  ),
                                  onTap: () async {
                                    await context.push(
                                      '/five-s/schedules/${schedule.id}',
                                    );
                                    refresh();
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
                                              Text(
                                                [
                                                  if (schedule.scheduledStart !=
                                                      null)
                                                    formatDate(
                                                      schedule.scheduledStart!,
                                                    ),
                                                  areaLabels[schedule
                                                      .fiveSAreaId],
                                                ].whereType<String>().join(
                                                  ' · ',
                                                ),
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
                ),
                DashboardSection(
                  title: 'Temuan gap & improvement 5S',
                  child: findingsValue.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => _SectionError(
                      message: error is AppFailure
                          ? error.message
                          : 'Gagal memuat temuan 5S.',
                      onRetry: () => ref.invalidate(fiveSGapFindingsProvider),
                    ),
                    data: (items) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DashboardKeyValueList(
                          rows: [
                            (label: 'Total temuan', value: '${items.length}'),
                            (
                              label: 'Terbuka',
                              value: '${openFindings.length}',
                            ),
                            (
                              label: 'Terlambat',
                              value: '${overdueFindings.length}',
                            ),
                            (label: 'Selesai', value: '$closedFindings'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (openFindings.isEmpty)
                          const Text(
                            'Tidak ada temuan 5S terbuka.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AimsColors.muted,
                            ),
                          )
                        else
                          for (final finding in openFindings.take(10))
                            InkWell(
                              key: Key(
                                'five-s-report-finding-${finding.id}',
                              ),
                              onTap: () async {
                                await context.push(
                                  '/capa/findings/${finding.id}',
                                );
                                ref.invalidate(fiveSGapFindingsProvider);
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
                                            '${finding.findingNo ?? 'Temuan'} · ${finding.title}',
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodyMedium,
                                          ),
                                          if (finding.dueDate != null)
                                            Text(
                                              'Jatuh tempo ${formatDate(finding.dueDate!)}${overdueFindings.contains(finding) ? ' · Terlambat' : ''}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AimsColors.muted,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    StatusBadge(status: finding.status),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
                DashboardSection(
                  title: 'Repeat issue 5S',
                  child: repeatValue.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => _SectionError(
                      message: error is AppFailure
                          ? error.message
                          : 'Gagal memuat repeat issue.',
                      onRetry: () => ref.invalidate(fiveSRepeatIssuesProvider),
                    ),
                    data: (issues) => issues.isEmpty
                        ? const Text(
                            'Belum ada kriteria gap yang berulang di minimal 2 penilaian.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AimsColors.muted,
                            ),
                          )
                        : Column(
                            children: [
                              for (var index = 0; index < issues.length; index++)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          issues[index].description.isNotEmpty
                                              ? '${issues[index].key} · ${issues[index].description}'
                                              : issues[index].key,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${issues[index].assessmentCount} penilaian',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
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

class _SectionError extends StatelessWidget {
  const _SectionError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: const TextStyle(fontSize: 13, color: AimsColors.nonComply),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ],
    );
  }
}
