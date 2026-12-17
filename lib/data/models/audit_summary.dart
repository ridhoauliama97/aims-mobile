import 'audit_plan.dart';

const _terminalStatuses = {'completed', 'closed', 'cancelled'};

class AuditSummary {
  const AuditSummary({
    required this.totalPlans,
    required this.statusCounts,
    required this.activeCount,
    required this.completedCount,
    required this.completionRate,
    required this.overduePlans,
    required this.upcomingPlans,
    required this.auditorLoad,
    required this.unitCoverage,
    required this.plans,
  });

  factory AuditSummary.fromPlans(
    List<AuditPlanSummary> plans, {
    required DateTime now,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final horizon = today.add(const Duration(days: 30));
    final statusCounts = <String, int>{};
    final auditorLoad = <String, int>{};
    final unitCoverage = <String, int>{};
    final overdue = <AuditPlanSummary>[];
    final upcoming = <AuditPlanSummary>[];
    var active = 0;
    var completed = 0;

    for (final plan in plans) {
      statusCounts[plan.status] = (statusCounts[plan.status] ?? 0) + 1;
      final terminal = _terminalStatuses.contains(plan.status);
      if (terminal) {
        if (plan.status == 'completed' || plan.status == 'closed') {
          completed += 1;
        }
        continue;
      }
      active += 1;
      final lead = plan.leadAuditorUserId;
      if (lead != null && lead.isNotEmpty) {
        auditorLoad[lead] = (auditorLoad[lead] ?? 0) + 1;
      }
      final unit = plan.organizationUnitId;
      if (unit != null && unit.isNotEmpty) {
        unitCoverage[unit] = (unitCoverage[unit] ?? 0) + 1;
      }
      final end = plan.plannedEnd;
      if (end != null && end.isBefore(today)) {
        overdue.add(plan);
      }
      final start = plan.plannedStart;
      if ((plan.status == 'planned' || plan.status == 'scheduled') &&
          start != null &&
          !start.isBefore(today) &&
          start.isBefore(horizon)) {
        upcoming.add(plan);
      }
    }

    overdue.sort((a, b) => (a.plannedEnd ?? today).compareTo(b.plannedEnd ?? today));
    upcoming.sort(
      (a, b) =>
          (a.plannedStart ?? horizon).compareTo(b.plannedStart ?? horizon),
    );

    return AuditSummary(
      totalPlans: plans.length,
      statusCounts: statusCounts,
      activeCount: active,
      completedCount: completed,
      completionRate: plans.isEmpty ? null : completed / plans.length,
      overduePlans: List.unmodifiable(overdue),
      upcomingPlans: List.unmodifiable(upcoming),
      auditorLoad: Map.unmodifiable(auditorLoad),
      unitCoverage: Map.unmodifiable(unitCoverage),
      plans: List.unmodifiable(plans),
    );
  }

  final int totalPlans;
  final Map<String, int> statusCounts;
  final int activeCount;
  final int completedCount;
  final double? completionRate;
  final List<AuditPlanSummary> overduePlans;
  final List<AuditPlanSummary> upcomingPlans;
  final Map<String, int> auditorLoad;
  final Map<String, int> unitCoverage;
  final List<AuditPlanSummary> plans;
}
