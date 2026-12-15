import 'finding.dart';

class AuditPlanDraft {
  const AuditPlanDraft({
    required this.auditProgramId,
    required this.title,
    required this.objective,
    required this.auditType,
    required this.organizationUnitId,
    required this.plannedStart,
    required this.plannedEnd,
    required this.leadAuditorUserId,
    required this.riskBasis,
    required this.processImportance,
    required this.previousResultsSummary,
    required this.scopeBasis,
    required this.changesAffectingQms,
    required this.auditCriteria,
    this.finding,
  });

  final String auditProgramId;
  final String title;
  final String objective;
  final String auditType;
  final String organizationUnitId;
  final DateTime plannedStart;
  final DateTime plannedEnd;
  final String leadAuditorUserId;
  final String riskBasis;
  final String processImportance;
  final String previousResultsSummary;
  final String scopeBasis;
  final String changesAffectingQms;
  final String auditCriteria;
  final FindingDraft? finding;

  Map<String, dynamic> toJson() => {
    ..._planFields,
    if (finding != null) 'finding': finding!.toJson(),
  };

  Map<String, dynamic> get _planFields => {
    'audit_program_id': auditProgramId,
    'title': title,
    'objective': objective,
    'audit_type': auditType,
    'organization_unit_id': organizationUnitId,
    'planned_start': _isoDate(plannedStart),
    'planned_end': _isoDate(plannedEnd),
    'lead_auditor_user_id': leadAuditorUserId,
    'risk_basis': riskBasis,
    'process_importance': processImportance,
    'previous_results_summary': previousResultsSummary,
    'scope_basis': scopeBasis,
    'changes_affecting_qms': changesAffectingQms,
    'audit_criteria': auditCriteria,
  };
}

class AuditScopeDraft {
  const AuditScopeDraft({
    required this.organizationUnitId,
    required this.isoStandardVersionId,
    required this.description,
  });

  final String organizationUnitId;
  final String isoStandardVersionId;
  final String description;

  Map<String, dynamic> toJson() => {
    'organization_unit_id': organizationUnitId,
    'iso_standard_version_id': isoStandardVersionId,
    'description': description,
  };
}

class AuditAuditorDraft {
  const AuditAuditorDraft({
    required this.userId,
    required this.employeeId,
    required this.auditorRole,
    required this.isLead,
    required this.independenceConfirmed,
    required this.independenceStatement,
    required this.competenceBasis,
  });

  final String userId;
  final String employeeId;
  final String auditorRole;
  final bool isLead;
  final bool independenceConfirmed;
  final String independenceStatement;
  final String competenceBasis;

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'employee_id': employeeId,
    'auditor_role': auditorRole,
    'is_lead': isLead,
    'independence_confirmed': independenceConfirmed,
    'independence_statement': independenceStatement,
    'competence_basis': competenceBasis,
  };
}

class AuditScheduleDraft {
  const AuditScheduleDraft({
    required this.scheduledStart,
    required this.scheduledEnd,
    this.location,
  });

  final DateTime scheduledStart;
  final DateTime scheduledEnd;
  final String? location;

  Map<String, dynamic> toJson() => {
    'scheduled_start': scheduledStart.toUtc().toIso8601String(),
    'scheduled_end': scheduledEnd.toUtc().toIso8601String(),
    if (location != null && location!.trim().isNotEmpty)
      'location': location!.trim(),
  };
}

class AuditPlanCreateFailure implements Exception {
  const AuditPlanCreateFailure({
    required this.planId,
    required this.step,
    required this.completed,
    required this.cause,
  });

  final String planId;
  final String step;
  final int completed;
  final Object cause;

  @override
  String toString() => 'Audit plan $planId failed at $step: $cause';
}

String _isoDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
