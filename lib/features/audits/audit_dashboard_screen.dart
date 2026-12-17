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
import '../../data/models/audit_plan.dart';
import '../../data/models/audit_summary.dart';
import '../home/module_access.dart';
import '../session/session_controller.dart';

const _auditStatusLabels = <String, String>{
  'draft': 'Draft',
  'planned': 'Direncanakan',
  'scheduled': 'Terjadwal',
  'in_progress': 'Berjalan',
  'completed': 'Selesai',
  'closed': 'Ditutup',
  'cancelled': 'Dibatalkan',
  'rejected': 'Ditolak',
};

const _auditStatusOrder = [
  'draft',
  'planned',
  'scheduled',
  'in_progress',
  'completed',
  'closed',
  'cancelled',
  'rejected',
];

final auditDashboardProvider = FutureProvider.autoDispose<AuditSummary>((
  ref,
) async {
  final profile = ref.watch(currentUserProfileProvider);
  final api = ref.watch(auditPlanApiProvider);
  final mine = profile == null || !auditShowsAll(profile);
  final plans = <AuditPlanSummary>[];
  var page = 1;
  while (page <= 20) {
    final result = await mapDioFailure(
      () => api.listPlans(mine: mine, page: page, pageSize: 50),
    );
    plans.addAll(result.items);
    if (plans.length >= result.total || result.items.isEmpty) {
      break;
    }
    page += 1;
  }
  return AuditSummary.fromPlans(plans, now: DateTime.now());
});

class AuditDashboardScreen extends ConsumerWidget {
  const AuditDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(auditDashboardProvider);
    final users = ref.watch(usersProvider).value ?? const {};
    final units = ref.watch(organizationUnitsProvider).value ?? const {};

    String userName(String id) => users[id] ?? 'Auditor';
    String unitName(String id) => units[id] ?? 'Unit';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Audit'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(auditDashboardProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<AuditSummary>(
        value: value,
        onRetry: () => ref.invalidate(auditDashboardProvider),
        builder: (data) {
          final load = data.auditorLoad.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final coverage = data.unitCoverage.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(auditDashboardProvider);
              try {
                await ref.read(auditDashboardProvider.future);
              } catch (_) {
                // The error state is rendered by AsyncView.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                MetricGrid(
                  items: [
                    DashboardMetric(
                      label: 'Total rencana',
                      value: '${data.totalPlans}',
                    ),
                    DashboardMetric(
                      label: 'Penyelesaian',
                      value: data.completionRate == null
                          ? '—'
                          : '${(data.completionRate! * 100).round()}%',
                      hint: '${data.completedCount} selesai/ditutup',
                    ),
                    DashboardMetric(
                      label: 'Masih aktif',
                      value: '${data.activeCount}',
                    ),
                    DashboardMetric(
                      label: 'Terlambat',
                      value: '${data.overduePlans.length}',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DashboardSection(
                  title: 'Status rencana audit',
                  child: DashboardStatusCounts(
                    counts: data.statusCounts,
                    labels: _auditStatusLabels,
                    order: _auditStatusOrder,
                    emptyText: 'Belum ada rencana audit.',
                  ),
                ),
                DashboardSection(
                  title: 'Beban auditor',
                  child: load.isEmpty
                      ? const Text(
                          'Belum ada penugasan auditor aktif.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : DashboardKeyValueList(
                          rows: [
                            for (final entry in load)
                              (
                                label: userName(entry.key),
                                value:
                                    '${entry.value} audit aktif',
                              ),
                          ],
                        ),
                ),
                DashboardSection(
                  title: 'Cakupan unit',
                  child: coverage.isEmpty
                      ? const Text(
                          'Belum ada data unit pada rencana aktif.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : DashboardKeyValueList(
                          rows: [
                            for (final entry in coverage)
                              (
                                label: unitName(entry.key),
                                value: '${entry.value} rencana',
                              ),
                          ],
                        ),
                ),
                DashboardSection(
                  title: 'Rencana terlambat',
                  child: data.overduePlans.isEmpty
                      ? const Text(
                          'Tidak ada rencana terlambat.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : Column(
                          children: [
                            for (final plan in data.overduePlans.take(8))
                              InkWell(
                                key: Key('audit-dashboard-overdue-${plan.id}'),
                                onTap: () async {
                                  await context.push('/audits/${plan.id}');
                                  ref.invalidate(auditDashboardProvider);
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
                                              '${plan.planNo} · ${plan.title}',
                                              style: Theme.of(
                                                context,
                                              ).textTheme.bodyMedium,
                                            ),
                                            if (plan.plannedEnd != null)
                                              Text(
                                                'Jatuh tempo ${formatDate(plan.plannedEnd!)}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AimsColors.muted,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      StatusBadge(status: plan.status),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
                DashboardSection(
                  title: 'Jadwal 30 hari ke depan',
                  child: data.upcomingPlans.isEmpty
                      ? const Text(
                          'Tidak ada rencana mendatang.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : Column(
                          children: [
                            for (final plan in data.upcomingPlans.take(8))
                              InkWell(
                                key: Key('audit-dashboard-upcoming-${plan.id}'),
                                onTap: () async {
                                  await context.push('/audits/${plan.id}');
                                  ref.invalidate(auditDashboardProvider);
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
                                              '${plan.planNo} · ${plan.title}',
                                              style: Theme.of(
                                                context,
                                              ).textTheme.bodyMedium,
                                            ),
                                            if (plan.plannedStart != null)
                                              Text(
                                                'Mulai ${formatDate(plan.plannedStart!)}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AimsColors.muted,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      StatusBadge(status: plan.status),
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
