import 'workflow_action.dart';

class LeaderStandardWorkRef {
  const LeaderStandardWorkRef({
    required this.id,
    required this.code,
    required this.name,
    this.employeeId,
    this.organizationUnitId,
    this.qmsProfileId,
    this.qmsOperationalControlId,
    this.teachingObjective,
    this.successCriteria,
    this.evidenceExpectation,
  });

  factory LeaderStandardWorkRef.fromJson(Map<String, dynamic> json) {
    return LeaderStandardWorkRef(
      id: json['id'] as String,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      employeeId: json['employee_id'] as String?,
      organizationUnitId: json['organization_unit_id'] as String?,
      qmsProfileId: json['qms_profile_id'] as String?,
      qmsOperationalControlId: json['qms_operational_control_id'] as String?,
      teachingObjective: json['teaching_objective'] as String?,
      successCriteria: json['success_criteria'] as String?,
      evidenceExpectation: json['evidence_expectation'] as String?,
    );
  }

  final String id;
  final String code;
  final String name;
  final String? employeeId;
  final String? organizationUnitId;
  final String? qmsProfileId;
  final String? qmsOperationalControlId;
  final String? teachingObjective;
  final String? successCriteria;
  final String? evidenceExpectation;
}

class P3ScheduleDraft {
  const P3ScheduleDraft({
    required this.leaderEmployeeId,
    required this.leaderStandardWorkId,
    required this.templateVersionId,
    this.title,
    this.scheduledStart,
    this.assessorUserId,
    this.organizationUnitId,
    this.qmsProfileId,
    this.qmsOperationalControlId,
    this.assessmentObjective,
    this.successCriteria,
    this.evidenceExpectation,
  });

  final String leaderEmployeeId;
  final String leaderStandardWorkId;
  final String templateVersionId;
  final String? title;
  final DateTime? scheduledStart;
  final String? assessorUserId;
  final String? organizationUnitId;
  final String? qmsProfileId;
  final String? qmsOperationalControlId;
  final String? assessmentObjective;
  final String? successCriteria;
  final String? evidenceExpectation;

  Map<String, dynamic> toJson() {
    final cleanTitle = title?.trim();
    return {
      'leader_employee_id': leaderEmployeeId,
      'leader_standard_work_id': leaderStandardWorkId,
      'p3_template_version_id': templateVersionId,
      if (cleanTitle != null && cleanTitle.isNotEmpty) 'title': cleanTitle,
      if (scheduledStart != null)
        'scheduled_start': scheduledStart!.toUtc().toIso8601String(),
      if (assessorUserId != null) 'assessor_user_id': assessorUserId,
      if (organizationUnitId != null)
        'organization_unit_id': organizationUnitId,
      if (qmsProfileId != null) 'qms_profile_id': qmsProfileId,
      if (qmsOperationalControlId != null)
        'qms_operational_control_id': qmsOperationalControlId,
      if (assessmentObjective != null)
        'assessment_objective': assessmentObjective,
      if (successCriteria != null) 'success_criteria': successCriteria,
      if (evidenceExpectation != null)
        'evidence_expectation': evidenceExpectation,
    };
  }
}

class P3ScheduleSummary {
  const P3ScheduleSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.leaderEmployeeId,
    required this.assessorUserId,
    required this.scheduledStart,
    required this.organizationUnitId,
    required this.templateVersionId,
  });

  factory P3ScheduleSummary.fromJson(Map<String, dynamic> json) {
    return P3ScheduleSummary(
      id: json['id'] as String,
      title: json['title'] as String?,
      status: json['status'] as String? ?? '',
      leaderEmployeeId: json['leader_employee_id'] as String? ?? '',
      assessorUserId: json['assessor_user_id'] as String?,
      scheduledStart: _date(json['scheduled_start']),
      organizationUnitId: json['organization_unit_id'] as String?,
      templateVersionId: json['p3_template_version_id'] as String?,
    );
  }

  final String id;
  final String? title;
  final String status;
  final String leaderEmployeeId;
  final String? assessorUserId;
  final DateTime? scheduledStart;
  final String? organizationUnitId;
  final String? templateVersionId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'status': status,
    'leader_employee_id': leaderEmployeeId,
    'assessor_user_id': assessorUserId,
    'scheduled_start': scheduledStart?.toIso8601String(),
    'organization_unit_id': organizationUnitId,
    'p3_template_version_id': templateVersionId,
  };
}

class P3ScheduleAssessmentRef {
  const P3ScheduleAssessmentRef({
    required this.id,
    required this.assessmentNo,
    required this.status,
    required this.totalScore,
  });

  factory P3ScheduleAssessmentRef.fromJson(Map<String, dynamic> json) {
    return P3ScheduleAssessmentRef(
      id: json['id'] as String,
      assessmentNo: json['assessment_no'] as String?,
      status: json['status'] as String? ?? '',
      totalScore: _double(json['total_score']),
    );
  }

  final String id;
  final String? assessmentNo;
  final String status;
  final double? totalScore;

  Map<String, dynamic> toJson() => {
    'id': id,
    'assessment_no': assessmentNo,
    'status': status,
    'total_score': totalScore,
  };
}

class P3ScheduleRecurrence {
  const P3ScheduleRecurrence({
    required this.id,
    required this.recurrenceRule,
    required this.startsOn,
    required this.endsOn,
    required this.timezone,
  });

  factory P3ScheduleRecurrence.fromJson(Map<String, dynamic> json) {
    return P3ScheduleRecurrence(
      id: json['id'] as String? ?? '',
      recurrenceRule: json['recurrence_rule'] as String? ?? '',
      startsOn: _date(json['starts_on']),
      endsOn: _date(json['ends_on']),
      timezone: json['timezone'] as String? ?? 'UTC',
    );
  }

  final String id;
  final String recurrenceRule;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final String timezone;

  Map<String, dynamic> toJson() => {
    'id': id,
    'recurrence_rule': recurrenceRule,
    'starts_on': startsOn?.toIso8601String(),
    'ends_on': endsOn?.toIso8601String(),
    'timezone': timezone,
  };
}

class P3ScheduleDetail {
  const P3ScheduleDetail({
    required this.summary,
    required this.assessment,
    required this.actions,
    required this.assessmentObjective,
    required this.successCriteria,
    required this.evidenceExpectation,
    required this.riskContext,
    this.recurrences = const [],
    this.generatedCount = 0,
    this.confidentialityLevel,
  });

  factory P3ScheduleDetail.fromJson(Map<String, dynamic> json) {
    final assessment = json['assessment'];
    return P3ScheduleDetail(
      summary: P3ScheduleSummary.fromJson(json),
      assessment: assessment is Map
          ? P3ScheduleAssessmentRef.fromJson(
              Map<String, dynamic>.from(assessment),
            )
          : null,
      actions: (json['actions'] as List? ?? const [])
          .whereType<Map>()
          .map((row) => WorkflowAction.fromJson(Map<String, dynamic>.from(row)))
          .toList(growable: false),
      assessmentObjective: json['assessment_objective'] as String?,
      successCriteria: json['success_criteria'] as String?,
      evidenceExpectation: json['evidence_expectation'] as String?,
      riskContext: json['risk_context'] as String?,
      recurrences: (json['recurrences'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (row) =>
                P3ScheduleRecurrence.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList(growable: false),
      generatedCount: (json['generated_count'] as num?)?.toInt() ?? 0,
      confidentialityLevel: json['confidentiality_level'] as String?,
    );
  }

  final P3ScheduleSummary summary;
  final P3ScheduleAssessmentRef? assessment;
  final List<WorkflowAction> actions;
  final String? assessmentObjective;
  final String? successCriteria;
  final String? evidenceExpectation;
  final String? riskContext;
  final List<P3ScheduleRecurrence> recurrences;
  final int generatedCount;
  final String? confidentialityLevel;

  String get id => summary.id;

  bool get canStart =>
      summary.status == 'scheduled' &&
      actions.any((action) => action.actionCode == 'start');
  bool get canSchedule =>
      actions.any((action) => action.actionCode == 'schedule');

  bool get canBeginVerification =>
      actions.any((action) => action.actionCode == 'begin_verification');

  bool get canVerify =>
      actions.any((action) => action.actionCode == 'verify');

  bool get canReject =>
      actions.any((action) => action.actionCode == 'reject');

  Map<String, dynamic> toJson() => {
    ...summary.toJson(),
    'assessment': assessment?.toJson(),
    'actions': actions.map((action) => action.toJson()).toList(),
    'assessment_objective': assessmentObjective,
    'success_criteria': successCriteria,
    'evidence_expectation': evidenceExpectation,
    'risk_context': riskContext,
    'recurrences': recurrences.map((row) => row.toJson()).toList(),
    'generated_count': generatedCount,
    'confidentiality_level': confidentialityLevel,
  };
}

DateTime? _date(Object? value) {
  if (value == null) {
    return null;
  }
  return DateTime.tryParse('$value');
}

double? _double(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse('$value');
}
