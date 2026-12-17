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
import '../../data/models/module_dashboard.dart';
import '../../data/models/p3_assessment.dart';
import '../../data/models/p3_report.dart';
import '../../data/models/p3_schedule.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

const _p3StatusLabels = <String, String>{
  'planned': 'Direncanakan',
  'scheduled': 'Terjadwal',
  'in_progress': 'Berjalan',
  'submitted': 'Menunggu verifikasi',
  'verification': 'Verifikasi',
  'completed': 'Selesai',
  'closed': 'Ditutup',
  'cancelled': 'Dibatalkan',
};

const _p3StatusOrder = [
  'planned',
  'scheduled',
  'in_progress',
  'submitted',
  'verification',
  'completed',
  'closed',
  'cancelled',
];

const _domainLabels = <(String, String)>[
  ('PENGAJARAN', 'Pengajaran'),
  ('PENGAWASAN', 'Pengawasan'),
  ('PENGONTROLAN', 'Pengontrolan'),
];

String _score(double? value) => value == null ? '—' : value.toStringAsFixed(1);

final p3ReportSchedulesProvider =
    FutureProvider.autoDispose<List<P3ScheduleSummary>>((ref) async {
      final api = ref.watch(p3ApiProvider);
      final items = <P3ScheduleSummary>[];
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

final p3GapFindingsProvider = FutureProvider.autoDispose<List<Finding>>((
  ref,
) async {
  final repository = ref.watch(findingRepositoryProvider);
  final items = <Finding>[];
  var page = 1;
  while (page <= 20) {
    final result = await repository.list(
      page: page,
      pageSize: 50,
      sourceModule: 'p3',
    );
    items.addAll(result.items);
    if (items.length >= result.total || result.items.isEmpty) {
      break;
    }
    page += 1;
  }
  return List.unmodifiable(items);
});

final p3RepeatGapsProvider = FutureProvider.autoDispose<List<P3RepeatGap>>((
  ref,
) async {
  final api = ref.watch(p3ApiProvider);
  final schedules = await ref.watch(p3ReportSchedulesProvider.future);
  final assessments = <P3Assessment>[];
  for (final schedule in schedules
      .where(
        (item) =>
            item.status == 'completed' ||
            item.status == 'verification' ||
            item.status == 'submitted',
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
      // Skip one assessment failure so other gaps still count.
    }
  }
  return findP3RepeatGaps(assessments);
});

class P3ReportScreen extends ConsumerStatefulWidget {
  const P3ReportScreen({super.key});

  @override
  ConsumerState<P3ReportScreen> createState() => _P3ReportScreenState();
}

class _P3ReportScreenState extends ConsumerState<P3ReportScreen> {
  int _year = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    if (profile != null && !can(profile, 'p3_dashboard:read')) {
      return Scaffold(
        appBar: AppBar(title: const Text('Laporan P3')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses laporan P3.'),
        ),
      );
    }
    final dashboardValue = ref.watch(p3DashboardProvider(_year));
    final schedulesValue = ref.watch(p3ReportSchedulesProvider);
    final findingsValue = ref.watch(p3GapFindingsProvider);
    final repeatValue = ref.watch(p3RepeatGapsProvider);
    final employees = ref.watch(p3EmployeesProvider).value ?? const {};
    final currentYear = DateTime.now().year;
    final years = [
      for (var year = currentYear; year >= currentYear - 4; year--) year,
    ];

    String leaderName(String id) => employees[id] ?? 'Pemimpin';

    Future<void> refresh() async {
      ref.invalidate(p3DashboardProvider(_year));
      ref.invalidate(p3ReportSchedulesProvider);
      ref.invalidate(p3GapFindingsProvider);
      ref.invalidate(p3RepeatGapsProvider);
      try {
        await Future.wait([
          ref.read(p3DashboardProvider(_year).future),
          ref.read(p3ReportSchedulesProvider.future),
          ref.read(p3GapFindingsProvider.future),
          ref.read(p3RepeatGapsProvider.future),
        ]);
      } catch (_) {
        // Section widgets render their own error state.
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan P3'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<P3Dashboard>(
        value: dashboardValue,
        onRetry: () => ref.invalidate(p3DashboardProvider(_year)),
        builder: (data) {
          final today = DateTime.now();
          final todayDay = DateTime(today.year, today.month, today.day);
          final findings = findingsValue.value ?? const <Finding>[];
          final openFindings = findings
              .where(
                (f) => f.status != 'closed' && f.status != 'cancelled',
              )
              .toList(growable: false);
          final overdueFindings = openFindings
              .where(
                (f) =>
                    f.dueDate != null &&
                    DateTime(
                      f.dueDate!.year,
                      f.dueDate!.month,
                      f.dueDate!.day,
                    ).isBefore(todayDay),
              )
              .toList(growable: false);
          final schedules = (schedulesValue.value ?? const [])
              .where(
                (s) =>
                    s.scheduledStart == null || s.scheduledStart!.year == _year,
              )
              .toList(growable: false);
          final missed = schedules
              .where(
                (s) =>
                    (s.status == 'planned' || s.status == 'scheduled') &&
                    s.scheduledStart != null &&
                    DateTime(
                      s.scheduledStart!.year,
                      s.scheduledStart!.month,
                      s.scheduledStart!.day,
                    ).isBefore(todayDay),
              )
              .toList(growable: false);
          final repeats = repeatValue.value ?? const <P3RepeatGap>[];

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
                      key: const Key('p3-report-year'),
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
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AimsColors.pending.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Data skor pemimpin bersifat terbatas untuk peran berwenang. Jangan membandingkan atau membagikan skor personel di luar keperluan resmi.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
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
                      label: 'Repeat gap',
                      value: repeatValue.isLoading ? '…' : '${repeats.length}',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DashboardSection(
                  title: 'Status jadwal & penilaian',
                  child: DashboardStatusCounts(
                    counts: data.schedulesByStatus,
                    labels: _p3StatusLabels,
                    order: _p3StatusOrder,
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
                  title: 'Pemantauan pemimpin',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DashboardKeyValueList(
                        rows: [
                          (
                            label: 'Pemimpin wajib',
                            value: '${data.leaderMonitoring.requiredCount}',
                          ),
                          (
                            label: 'Sudah submit',
                            value: '${data.leaderMonitoring.submittedCount}',
                          ),
                          (
                            label: 'Belum submit',
                            value:
                                '${data.leaderMonitoring.notSubmittedCount}',
                          ),
                          (
                            label: 'Review HRD pending',
                            value: '${data.hrdReview.pending}',
                          ),
                        ],
                      ),
                      if (data.topLeaders.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Peringkat pemimpin',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        for (var i = 0; i < data.topLeaders.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 28,
                                  child: Text('#${i + 1}'),
                                ),
                                Expanded(
                                  child: Text(
                                    leaderName(
                                      data.topLeaders[i].leaderEmployeeId,
                                    ),
                                  ),
                                ),
                                Text(
                                  _score(
                                    data.topLeaders[i].averageTotalScore,
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                DashboardSection(
                  title: 'Jadwal P3',
                  child: schedulesValue.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => _SectionError(
                      message: error is AppFailure
                          ? error.message
                          : 'Gagal memuat jadwal P3.',
                      onRetry: () => ref.invalidate(p3ReportSchedulesProvider),
                    ),
                    data: (_) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (missed.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              '${missed.length} jadwal LSW terlewat (belum selesai melewati jadwal).',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AimsColors.nonComply,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (schedules.isEmpty)
                          const Text(
                            'Belum ada jadwal P3 pada tahun ini.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AimsColors.muted,
                            ),
                          )
                        else
                          for (final schedule in schedules)
                            InkWell(
                              key: Key('p3-report-schedule-${schedule.id}'),
                              onTap: () async {
                                await context.push(
                                  '/p3/schedules/${schedule.id}',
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
                                                leaderName(
                                                  schedule.leaderEmployeeId,
                                                ),
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodyMedium,
                                          ),
                                          Text(
                                            [
                                              leaderName(
                                                schedule.leaderEmployeeId,
                                              ),
                                              if (schedule.scheduledStart !=
                                                  null)
                                                formatDate(
                                                  schedule.scheduledStart!,
                                                ),
                                              if (missed.contains(schedule))
                                                'Terlewat',
                                            ].join(' · '),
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
                  title: 'Temuan gap & improvement P3',
                  child: findingsValue.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => _SectionError(
                      message: error is AppFailure
                          ? error.message
                          : 'Gagal memuat temuan P3.',
                      onRetry: () => ref.invalidate(p3GapFindingsProvider),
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
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (openFindings.isEmpty)
                          const Text(
                            'Tidak ada temuan P3 terbuka.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AimsColors.muted,
                            ),
                          )
                        else
                          for (final finding in openFindings.take(10))
                            InkWell(
                              key: Key('p3-report-finding-${finding.id}'),
                              onTap: () async {
                                await context.push(
                                  '/capa/findings/${finding.id}',
                                );
                                ref.invalidate(p3GapFindingsProvider);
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
                  title: 'Coaching, masalah & repeat gap',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DashboardKeyValueList(
                        rows: [
                          (
                            label: 'Catatan coaching',
                            value: '${data.coaching.records}',
                          ),
                          (
                            label: 'Follow-up coaching terbuka',
                            value: '${data.coaching.openFollowups}',
                          ),
                          (
                            label: 'Masalah terdaftar',
                            value: '${data.problems.registered}',
                          ),
                          (
                            label: 'Masalah menjadi temuan',
                            value: '${data.problems.findingRaised}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      repeatValue.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (error, _) => _SectionError(
                          message: error is AppFailure
                              ? error.message
                              : 'Gagal memuat repeat gap.',
                          onRetry: () =>
                              ref.invalidate(p3RepeatGapsProvider),
                        ),
                        data: (gaps) => gaps.isEmpty
                            ? const Text(
                                'Belum ada kriteria gap yang berulang di minimal 2 penilaian.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AimsColors.muted,
                                ),
                              )
                            : Column(
                                children: [
                                  for (final gap in gaps)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              gap.description.isNotEmpty
                                                  ? '${gap.key} · ${gap.description}'
                                                  : gap.key,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '${gap.assessmentCount} penilaian',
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
