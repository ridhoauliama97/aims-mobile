import 'workflow_action.dart';

class FiveSScheduleDraft {
  const FiveSScheduleDraft({
    required this.areaId,
    this.title,
    this.scheduledStart,
    this.assessorUserId,
  });

  final String areaId;
  final String? title;
  final DateTime? scheduledStart;
  final String? assessorUserId;

  Map<String, dynamic> toJson() => {
    'five_s_area_id': areaId,
    if (title != null && title!.trim().isNotEmpty) 'title': title!.trim(),
    if (scheduledStart != null)
      'scheduled_start': scheduledStart!.toUtc().toIso8601String(),
    if (assessorUserId != null) 'assessor_user_id': assessorUserId,
  };
}

class FiveSScheduleSummary {
  const FiveSScheduleSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.scheduledStart,
    required this.fiveSAreaId,
    required this.organizationUnitId,
    required this.assessorUserId,
  });

  factory FiveSScheduleSummary.fromJson(Map<String, dynamic> json) {
    return FiveSScheduleSummary(
      id: json['id'] as String,
      title: json['title'] as String?,
      status: json['status'] as String? ?? '',
      scheduledStart: _date(json['scheduled_start']),
      fiveSAreaId: json['five_s_area_id'] as String? ?? '',
      organizationUnitId: json['organization_unit_id'] as String?,
      assessorUserId: json['assessor_user_id'] as String?,
    );
  }

  final String id;
  final String? title;
  final String status;
  final DateTime? scheduledStart;
  final String fiveSAreaId;
  final String? organizationUnitId;
  final String? assessorUserId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'status': status,
    'scheduled_start': scheduledStart?.toIso8601String(),
    'five_s_area_id': fiveSAreaId,
    'organization_unit_id': organizationUnitId,
    'assessor_user_id': assessorUserId,
  };
}

class FiveSAreaRef {
  const FiveSAreaRef({required this.id, required this.areaId});

  factory FiveSAreaRef.fromJson(Map<String, dynamic> json) {
    return FiveSAreaRef(
      id: json['id'] as String,
      areaId: json['area_id'] as String?,
    );
  }

  final String id;
  final String? areaId;

  Map<String, dynamic> toJson() => {'id': id, 'area_id': areaId};
}

class FiveSPatrolRef {
  const FiveSPatrolRef({required this.patrolNo, required this.patrolledAt});

  factory FiveSPatrolRef.fromJson(Map<String, dynamic> json) {
    return FiveSPatrolRef(
      patrolNo: json['patrol_no'] as String?,
      patrolledAt: _date(json['patrolled_at']),
    );
  }

  final String? patrolNo;
  final DateTime? patrolledAt;

  Map<String, dynamic> toJson() => {
    'patrol_no': patrolNo,
    'patrolled_at': patrolledAt?.toIso8601String(),
  };
}

class FiveSScheduleAssessmentRef {
  const FiveSScheduleAssessmentRef({
    required this.id,
    required this.assessmentNo,
    required this.status,
    required this.totalScore,
  });

  factory FiveSScheduleAssessmentRef.fromJson(Map<String, dynamic> json) {
    return FiveSScheduleAssessmentRef(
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

class FiveSArea {
  const FiveSArea({
    required this.id,
    required this.areaCode,
    required this.areaName,
  });

  factory FiveSArea.fromJson(Map<String, dynamic> json) {
    return FiveSArea(
      id: json['id'] as String,
      areaCode: json['area_code'] as String?,
      areaName: json['area_name'] as String?,
    );
  }

  final String id;
  final String? areaCode;
  final String? areaName;

  String get label {
    final code = areaCode?.trim() ?? '';
    final name = areaName?.trim() ?? '';
    if (code.isNotEmpty && name.isNotEmpty) {
      return '$code — $name';
    }
    if (name.isNotEmpty) {
      return name;
    }
    if (code.isNotEmpty) {
      return code;
    }
    return 'Area 5S';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'area_code': areaCode,
    'area_name': areaName,
  };
}

class FiveSScheduleDetail {
  const FiveSScheduleDetail({
    required this.summary,
    required this.area,
    required this.patrol,
    required this.assessment,
    required this.actions,
    required this.assessmentObjective,
    required this.successCriteria,
    required this.evidenceExpectation,
    required this.riskContext,
  });

  factory FiveSScheduleDetail.fromJson(Map<String, dynamic> json) {
    final area = json['area'];
    final patrol = json['patrol'];
    final assessment = json['assessment'];
    return FiveSScheduleDetail(
      summary: FiveSScheduleSummary.fromJson(json),
      area: area is Map ? FiveSAreaRef.fromJson(Map<String, dynamic>.from(area)) : null,
      patrol: patrol is Map
          ? FiveSPatrolRef.fromJson(Map<String, dynamic>.from(patrol))
          : null,
      assessment: assessment is Map
          ? FiveSScheduleAssessmentRef.fromJson(Map<String, dynamic>.from(assessment))
          : null,
      actions: _list(json['actions'], WorkflowAction.fromJson),
      assessmentObjective: json['assessment_objective'] as String?,
      successCriteria: json['success_criteria'] as String?,
      evidenceExpectation: json['evidence_expectation'] as String?,
      riskContext: json['risk_context'] as String?,
    );
  }

  final FiveSScheduleSummary summary;
  final FiveSAreaRef? area;
  final FiveSPatrolRef? patrol;
  final FiveSScheduleAssessmentRef? assessment;
  final List<WorkflowAction> actions;
  final String? assessmentObjective;
  final String? successCriteria;
  final String? evidenceExpectation;
  final String? riskContext;

  String get id => summary.id;
  String get status => summary.status;

  bool get canStart => actions.any((action) => action.actionCode == 'start');
  bool get canSchedule => actions.any((action) => action.actionCode == 'schedule');
  bool get canAssess => actions.any((action) => action.actionCode == 'assess');
  bool get canCalculate => actions.any((action) => action.actionCode == 'calculate');
  bool get canComplete => actions.any((action) => action.actionCode == 'complete');
  bool get canEvaluateGaps =>
      actions.any((action) => action.actionCode == 'evaluate_gaps');

  Map<String, dynamic> toJson() => {
    ...summary.toJson(),
    'area': area?.toJson(),
    'patrol': patrol?.toJson(),
    'assessment': assessment?.toJson(),
    'actions': actions.map((action) => action.toJson()).toList(),
    'assessment_objective': assessmentObjective,
    'success_criteria': successCriteria,
    'evidence_expectation': evidenceExpectation,
    'risk_context': riskContext,
  };
}

DateTime? _date(Object? value) => value is String ? DateTime.tryParse(value) : null;

double? _double(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse('$value');
}

List<T> _list<T>(Object? value, T Function(Map<String, dynamic>) parse) {
  if (value is! List) {
    return <T>[];
  }
  return value
      .whereType<Map>()
      .map((row) => parse(Map<String, dynamic>.from(row)))
      .toList(growable: false);
}
