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
import '../../data/models/audit_summary.dart';
import '../../data/models/finding.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';
import 'audit_dashboard_screen.dart';

final auditFindingsProvider = FutureProvider.autoDispose<List<Finding>>((
  ref,
) async {
  final repository = ref.watch(findingRepositoryProvider);
  final items = <Finding>[];
  var page = 1;
  while (page <= 20) {
    final result = await repository.list(page: page, pageSize: 50);
    items.addAll(result.items);
    if (items.length >= result.total || result.items.isEmpty) {
      break;
    }
    page += 1;
  }
  return items
      .where((finding) => finding.sourceModule == 'audit')
      .toList(growable: false);
});

class AuditReportScreen extends ConsumerWidget {
  const AuditReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    if (profile != null && !can(profile, 'audit_plans:read')) {
      return Scaffold(
        appBar: AppBar(title: const Text('Laporan Audit')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses laporan audit.'),
        ),
      );
    }
    final summaryValue = ref.watch(auditDashboardProvider);
    final findingsValue = ref.watch(auditFindingsProvider);
    final units = ref.watch(organizationUnitsProvider).value ?? const {};
    final processes = ref.watch(businessProcessesProvider).value ?? const [];

    Future<void> refresh() async {
      ref.invalidate(auditDashboardProvider);
      ref.invalidate(auditFindingsProvider);
      ref.invalidate(businessProcessesProvider);
      try {
        await Future.wait([
          ref.read(auditDashboardProvider.future),
          ref.read(auditFindingsProvider.future),
          ref.read(businessProcessesProvider.future),
        ]);
      } catch (_) {
        // Error states are rendered by AsyncView.
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Audit'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(auditDashboardProvider);
              ref.invalidate(auditFindingsProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<AuditSummary>(
        value: summaryValue,
        onRetry: () => ref.invalidate(auditDashboardProvider),
        builder: (summary) {
          final findings = findingsValue.value ?? const <Finding>[];
          final openFindings = findings
              .where((f) => f.status != 'closed' && f.status != 'cancelled')
              .length;
          final closedFindings = findings
              .where((f) => f.status == 'closed')
              .length;
          final unitIds = <String>{
            ...units.keys,
            ...summary.unitCoverage.keys,
          }.toList()..sort(
            (a, b) => (units[a] ?? a).compareTo(units[b] ?? b),
          );
          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                MetricGrid(
                  items: [
                    DashboardMetric(
                      label: 'Total rencana',
                      value: '${summary.totalPlans}',
                    ),
                    DashboardMetric(
                      label: 'Penyelesaian',
                      value: summary.completionRate == null
                          ? '—'
                          : '${(summary.completionRate! * 100).round()}%',
                    ),
                    DashboardMetric(
                      label: 'Terlambat',
                      value: '${summary.overduePlans.length}',
                    ),
                    DashboardMetric(
                      label: 'Temuan audit terbuka',
                      value: findingsValue.isLoading ? '…' : '$openFindings',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DashboardSection(
                  title: 'Cakupan entitas audit (universe)',
                  child: unitIds.isEmpty
                      ? const Text(
                          'Belum ada data entitas organisasi.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final id in unitIds)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(child: Text(units[id] ?? id)),
                                    Text(
                                      '${summary.unitCoverage[id] ?? 0} rencana aktif',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 4),
                            const Text(
                              'Diturunkan dari entitas organisasi dan rencana audit aktif.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AimsColors.muted,
                              ),
                            ),
                          ],
                        ),
                ),
                DashboardSection(
                  title: 'Proses bisnis (universe)',
                  child: processes.isEmpty
                      ? const Text(
                          'Belum ada data proses bisnis.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final process in processes)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Text(process.label),
                              ),
                          ],
                        ),
                ),
                DashboardSection(
                  title: 'Daftar rencana audit',
                  child: summary.plans.isEmpty
                      ? const Text(
                          'Belum ada rencana audit.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AimsColors.muted,
                          ),
                        )
                      : Column(
                          children: [
                            for (final plan in summary.plans)
                              InkWell(
                                key: Key('audit-report-plan-${plan.id}'),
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
                                            Text(
                                              formatDateRange(
                                                plan.plannedStart,
                                                plan.plannedEnd,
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
                                      StatusBadge(status: plan.status),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
                DashboardSection(
                  title: 'Temuan audit',
                  child: findingsValue.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => Row(
                      children: [
                        Expanded(
                          child: Text(
                            error is AppFailure
                                ? error.message
                                : 'Gagal memuat temuan audit.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AimsColors.nonComply,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(auditFindingsProvider),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                    data: (items) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DashboardKeyValueList(
                          rows: [
                            (label: 'Total', value: '${items.length}'),
                            (label: 'Terbuka', value: '$openFindings'),
                            (label: 'Selesai', value: '$closedFindings'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (items.isEmpty)
                          const Text(
                            'Belum ada temuan dari audit.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AimsColors.muted,
                            ),
                          )
                        else
                          for (final finding in items.take(10))
                            InkWell(
                              key: Key('audit-report-finding-${finding.id}'),
                              onTap: () async {
                                await context.push(
                                  '/capa/findings/${finding.id}',
                                );
                                ref.invalidate(auditFindingsProvider);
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
                                            finding.findingNo ?? 'Temuan',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AimsColors.muted,
                                            ),
                                          ),
                                          Text(
                                            finding.title,
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodyMedium,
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
              ],
            ),
          );
        },
      ),
    );
  }
}
