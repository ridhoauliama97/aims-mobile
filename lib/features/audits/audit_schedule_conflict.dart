import '../../data/models/audit_plan.dart';

class AuditScheduleConflict {
  const AuditScheduleConflict({
    required this.planId,
    required this.planNo,
    required this.title,
    required this.plannedStart,
    required this.plannedEnd,
    required this.reason,
  });

  final String planId;
  final String planNo;
  final String title;
  final DateTime plannedStart;
  final DateTime plannedEnd;
  final String reason;
}

List<AuditScheduleConflict> findAuditScheduleConflicts({
  required List<AuditPlanSummary> plans,
  required String currentPlanId,
  required String? leadAuditorUserId,
  String? organizationUnitId,
  required DateTime start,
  required DateTime end,
}) {
  final hasLead = leadAuditorUserId != null && leadAuditorUserId.trim().isNotEmpty;
  final hasUnit = organizationUnitId != null && organizationUnitId.trim().isNotEmpty;
  if (!hasLead && !hasUnit) {
    return const [];
  }
  final startDay = DateTime(start.year, start.month, start.day);
  final endDay = DateTime(end.year, end.month, end.day);
  final conflicts = <AuditScheduleConflict>[];
  for (final plan in plans) {
    if (plan.id == currentPlanId ||
        !const {'planned', 'scheduled', 'in_progress'}.contains(plan.status)) {
      continue;
    }
    final sameLead = hasLead && plan.leadAuditorUserId == leadAuditorUserId;
    final sameUnit = hasUnit && plan.organizationUnitId == organizationUnitId;
    if (!sameLead && !sameUnit) {
      continue;
    }
    final plannedStart = plan.plannedStart;
    final plannedEnd = plan.plannedEnd;
    if (plannedStart == null || plannedEnd == null) {
      continue;
    }
    final planStartDay = DateTime(
      plannedStart.year,
      plannedStart.month,
      plannedStart.day,
    );
    final planEndDay = DateTime(
      plannedEnd.year,
      plannedEnd.month,
      plannedEnd.day,
    );
    if (!endDay.isBefore(planStartDay) && !startDay.isAfter(planEndDay)) {
      conflicts.add(
        AuditScheduleConflict(
          planId: plan.id,
          planNo: plan.planNo,
          title: plan.title,
          plannedStart: plannedStart,
          plannedEnd: plannedEnd,
          reason: [
            if (sameLead) 'Auditor utama sama',
            if (sameUnit) 'Unit auditee sama',
          ].join(' · '),
        ),
      );
    }
  }
  conflicts.sort((a, b) => a.plannedStart.compareTo(b.plannedStart));
  return conflicts;
}
