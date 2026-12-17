import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../data/models/module_dashboard.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

const _statusLabels = <String, String>{
  'planned': 'Direncanakan',
  'scheduled': 'Terjadwal',
  'in_progress': 'Berjalan',
  'submitted': 'Menunggu verifikasi',
  'verification': 'Verifikasi',
  'completed': 'Selesai',
  'closed': 'Ditutup',
  'cancelled': 'Dibatalkan',
};

const _statusOrder = [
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

class P3DashboardScreen extends ConsumerStatefulWidget {
  const P3DashboardScreen({super.key});

  @override
  ConsumerState<P3DashboardScreen> createState() => _P3DashboardScreenState();
}

class _P3DashboardScreenState extends ConsumerState<P3DashboardScreen> {
  int _year = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    final canRead = profile == null || can(profile, 'p3_dashboard:read');
    if (!canRead) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dashboard P3')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses dashboard P3.'),
        ),
      );
    }
    final value = ref.watch(p3DashboardProvider(_year));
    final previousValue = ref.watch(p3DashboardProvider(_year - 1));
    final employees = ref.watch(p3EmployeesProvider).value ?? const {};
    final currentYear = DateTime.now().year;
    final years = [for (var year = currentYear; year >= currentYear - 4; year--) year];

    String leaderName(String employeeId) =>
        employees[employeeId] ?? 'Pemimpin';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard P3'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(p3DashboardProvider(_year)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<P3Dashboard>(
        value: value,
        onRetry: () => ref.invalidate(p3DashboardProvider(_year)),
        builder: (data) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(p3DashboardProvider(_year));
              try {
                await ref.read(p3DashboardProvider(_year).future);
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
                      key: const Key('p3-dashboard-year'),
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
                      label: 'Menunggu review HRD',
                      value: '${data.hrdReview.pending}',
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
                      final countDelta =
                          data.completedAssessments - prev.completedAssessments;
                      final gapDelta =
                          data.gapFindings.open - prev.gapFindings.open;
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
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (data.leaderMonitoring.leaders.isEmpty)
                        const Text(
                          'Belum ada data pemimpin.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      else
                        for (final leader in data.leaderMonitoring.leaders)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    leaderName(leader.leaderEmployeeId),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
                                  ),
                                ),
                                Text(
                                  leader.submitted ? 'Sudah submit' : 'Belum submit',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: leader.submitted
                                        ? AimsColors.comply
                                        : AimsColors.pending,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _score(leader.averageTotalScore),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
                DashboardSection(
                  title: 'Peringkat pemimpin',
                  child: data.topLeaders.isEmpty
                      ? const Text(
                          'Belum ada peringkat pemimpin.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : Column(
                          children: [
                            for (var index = 0;
                                index < data.topLeaders.length;
                                index++) ...[
                              if (index > 0) const Divider(height: 18),
                              Row(
                                children: [
                                  SizedBox(
                                    width: 34,
                                    child: Text(
                                      '#${index + 1}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      leaderName(
                                        data.topLeaders[index]
                                            .leaderEmployeeId,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _score(
                                      data.topLeaders[index].averageTotalScore,
                                    ),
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
                  title: 'Registrasi masalah',
                  child: DashboardKeyValueList(
                    rows: [
                      (
                        label: 'Terdaftar',
                        value: '${data.problems.registered}',
                      ),
                      (
                        label: 'Menjadi temuan',
                        value: '${data.problems.findingRaised}',
                      ),
                    ],
                  ),
                ),
                DashboardSection(
                  title: 'Coaching',
                  child: DashboardKeyValueList(
                    rows: [
                      (
                        label: 'Catatan coaching',
                        value: '${data.coaching.records}',
                      ),
                      (
                        label: 'Follow-up terbuka',
                        value: '${data.coaching.openFollowups}',
                      ),
                      (
                        label: 'Follow-up selesai',
                        value: '${data.coaching.doneFollowups}',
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
