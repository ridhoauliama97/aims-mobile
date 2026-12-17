import 'workflow_action.dart';

class AuditPlanSummary {
  const AuditPlanSummary({
    required this.id,
    required this.planNo,
    required this.title,
    required this.status,
    required this.plannedStart,
    required this.plannedEnd,
    required this.organizationUnitId,
    required this.leadAuditorUserId,
  });

  factory AuditPlanSummary.fromJson(Map<String, dynamic> json) {
    return AuditPlanSummary(
      id: json['id'] as String,
      planNo: json['plan_no'] as String? ?? '',
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? 'draft',
      plannedStart: _date(json['planned_start']),
      plannedEnd: _date(json['planned_end']),
      organizationUnitId: json['organization_unit_id'] as String?,
      leadAuditorUserId: json['lead_auditor_user_id'] as String?,
    );
  }

  final String id;
  final String planNo;
  final String title;
  final String status;
  final DateTime? plannedStart;
  final DateTime? plannedEnd;
  final String? organizationUnitId;
  final String? leadAuditorUserId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'plan_no': planNo,
    'title': title,
    'status': status,
    'planned_start': plannedStart?.toIso8601String(),
    'planned_end': plannedEnd?.toIso8601String(),
    'organization_unit_id': organizationUnitId,
    'lead_auditor_user_id': leadAuditorUserId,
  };
}

class AuditExecutionRef {
  const AuditExecutionRef({
    required this.id,
    required this.executionNo,
    required this.status,
  });

  factory AuditExecutionRef.fromJson(Map<String, dynamic> json) {
    return AuditExecutionRef(
      id: json['id'] as String,
      executionNo: json['execution_no'] as String?,
      status: json['status'] as String? ?? '',
    );
  }

  final String id;
  final String? executionNo;
  final String status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'execution_no': executionNo,
    'status': status,
  };
}

class PlanAuditor {
  const PlanAuditor({required this.userId, required this.isLead});

  factory PlanAuditor.fromJson(Map<String, dynamic> json) {
    return PlanAuditor(
      userId: json['user_id'] as String,
      isLead: json['is_lead'] as bool? ?? false,
    );
  }

  final String userId;
  final bool isLead;

  Map<String, dynamic> toJson() => {'user_id': userId, 'is_lead': isLead};
}

class AuditScheduleRef {
  const AuditScheduleRef({
    required this.scheduledStart,
    required this.scheduledEnd,
    required this.status,
  });

  factory AuditScheduleRef.fromJson(Map<String, dynamic> json) {
    return AuditScheduleRef(
      scheduledStart: _date(json['scheduled_start']),
      scheduledEnd: _date(json['scheduled_end']),
      status: json['status'] as String? ?? '',
    );
  }

  final DateTime? scheduledStart;
  final DateTime? scheduledEnd;
  final String status;

  Map<String, dynamic> toJson() => {
    'scheduled_start': scheduledStart?.toIso8601String(),
    'scheduled_end': scheduledEnd?.toIso8601String(),
    'status': status,
  };
}

class AuditScopeRef {
  const AuditScopeRef({required this.organizationUnitId, this.description});

  factory AuditScopeRef.fromJson(Map<String, dynamic> json) {
    return AuditScopeRef(
      organizationUnitId: json['organization_unit_id'] as String?,
      description: json['description'] as String?,
    );
  }

  final String? organizationUnitId;
  final String? description;

  Map<String, dynamic> toJson() => {
    'organization_unit_id': organizationUnitId,
    'description': description,
  };
}

class PlanFindingRef {
  const PlanFindingRef({
    required this.id,
    required this.findingNo,
    required this.status,
    required this.title,
    this.dueDate,
    this.correctiveActions = const [],
  });

  factory PlanFindingRef.fromJson(Map<String, dynamic> json) {
    return PlanFindingRef(
      id: json['id'] as String,
      findingNo: json['finding_no'] as String?,
      status: json['status'] as String? ?? '',
      title: json['title'] as String? ?? '',
      dueDate: _date(json['due_date']),
      correctiveActions: _list(
        json['corrective_actions'],
        PlanCapaRef.fromJson,
      ),
    );
  }

  final String id;
  final String? findingNo;
  final String status;
  final String title;
  final DateTime? dueDate;
  final List<PlanCapaRef> correctiveActions;

  Map<String, dynamic> toJson() => {
    'id': id,
    'finding_no': findingNo,
    'status': status,
    'title': title,
    'due_date': dueDate?.toIso8601String(),
    'corrective_actions': [
      for (final action in correctiveActions) action.toJson(),
    ],
  };
}

class PlanCapaRef {
  const PlanCapaRef({
    required this.id,
    required this.actionNo,
    required this.title,
    required this.status,
    this.dueDate,
  });

  factory PlanCapaRef.fromJson(Map<String, dynamic> json) {
    return PlanCapaRef(
      id: json['id'] as String,
      actionNo: json['action_no'] as String? ?? '',
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
      dueDate: _date(json['due_date']),
    );
  }

  final String id;
  final String actionNo;
  final String title;
  final String status;
  final DateTime? dueDate;

  Map<String, dynamic> toJson() => {
    'id': id,
    'action_no': actionNo,
    'title': title,
    'status': status,
    'due_date': dueDate?.toIso8601String(),
  };
}

class AuditPlanDetail {
  const AuditPlanDetail({
    required this.summary,
    required this.objective,
    required this.auditType,
    required this.execution,
    required this.actions,
    required this.auditors,
    required this.schedules,
    required this.scopes,
    required this.findings,
    this.programmeName,
    this.riskBasis,
    this.processImportance,
    this.previousResultsSummary,
    this.scopeBasis,
    this.changesAffectingQms,
    this.auditCriteria,
  });

  factory AuditPlanDetail.fromJson(Map<String, dynamic> json) {
    final execution = json['execution'];
    final programme = json['programme'];
    return AuditPlanDetail(
      summary: AuditPlanSummary.fromJson(json),
      objective: json['objective'] as String?,
      auditType: json['audit_type'] as String?,
      execution: execution is Map
          ? AuditExecutionRef.fromJson(Map<String, dynamic>.from(execution))
          : null,
      actions: _list(json['actions'], WorkflowAction.fromJson),
      auditors: _list(json['auditors'], PlanAuditor.fromJson),
      schedules: _list(json['schedules'], AuditScheduleRef.fromJson),
      scopes: _list(json['scopes'], AuditScopeRef.fromJson),
      findings: _list(json['findings'], PlanFindingRef.fromJson),
      programmeName: programme is Map ? programme['name'] as String? : null,
      riskBasis: json['risk_basis'] as String?,
      processImportance: json['process_importance'] as String?,
      previousResultsSummary: json['previous_results_summary'] as String?,
      scopeBasis: json['scope_basis'] as String?,
      changesAffectingQms: json['changes_affecting_qms'] as String?,
      auditCriteria: json['audit_criteria'] as String?,
    );
  }

  final AuditPlanSummary summary;
  final String? objective;
  final String? auditType;
  final AuditExecutionRef? execution;
  final List<WorkflowAction> actions;
  final List<PlanAuditor> auditors;
  final List<AuditScheduleRef> schedules;
  final List<AuditScopeRef> scopes;
  final List<PlanFindingRef> findings;
  final String? programmeName;
  final String? riskBasis;
  final String? processImportance;
  final String? previousResultsSummary;
  final String? scopeBasis;
  final String? changesAffectingQms;
  final String? auditCriteria;

  String get id => summary.id;

  Map<String, dynamic> toJson() => {
    ...summary.toJson(),
    'objective': objective,
    'audit_type': auditType,
    'execution': execution?.toJson(),
    'actions': actions.map((action) => action.toJson()).toList(),
    'auditors': auditors.map((auditor) => auditor.toJson()).toList(),
    'schedules': schedules.map((schedule) => schedule.toJson()).toList(),
    'scopes': scopes.map((scope) => scope.toJson()).toList(),
    'findings': findings.map((finding) => finding.toJson()).toList(),
    'programmeName': programmeName,
    'risk_basis': riskBasis,
    'process_importance': processImportance,
    'previous_results_summary': previousResultsSummary,
    'scope_basis': scopeBasis,
    'changes_affecting_qms': changesAffectingQms,
    'audit_criteria': auditCriteria,
  };
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

List<T> _list<T>(Object? value, T Function(Map<String, dynamic>) parse) {
  if (value is! List) {
    return <T>[];
  }
  return value
      .whereType<Map>()
      .map((row) => parse(Map<String, dynamic>.from(row)))
      .toList(growable: false);
}
