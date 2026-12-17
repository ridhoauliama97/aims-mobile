import 'finding.dart';
import 'workflow_action.dart';

const _capaAcceptingStatuses = {
  'assigned',
  'action_planned',
  'in_progress',
  'rejected',
};

const _editableStatuses = {
  'open',
  'assigned',
  'action_planned',
  'in_progress',
  'rejected',
  'reopened',
};

class FindingAssignmentRef {
  const FindingAssignmentRef({
    this.assigneeUserId,
    this.assigneeEmployeeId,
    this.assigneeOrganizationUnitId,
  });

  factory FindingAssignmentRef.fromJson(Map<String, dynamic> json) {
    return FindingAssignmentRef(
      assigneeUserId: json['assignee_user_id'] as String?,
      assigneeEmployeeId: json['assignee_employee_id'] as String?,
      assigneeOrganizationUnitId:
          json['assignee_organization_unit_id'] as String?,
    );
  }

  final String? assigneeUserId;
  final String? assigneeEmployeeId;
  final String? assigneeOrganizationUnitId;

  Map<String, dynamic> toJson() => {
    'assignee_user_id': assigneeUserId,
    'assignee_employee_id': assigneeEmployeeId,
    'assignee_organization_unit_id': assigneeOrganizationUnitId,
  };
}

class FindingSourceRef {
  const FindingSourceRef({required this.sourceType, this.sourceId});

  factory FindingSourceRef.fromJson(Map<String, dynamic> json) {
    return FindingSourceRef(
      sourceType: json['source_type'] as String? ?? '',
      sourceId: json['source_id'] as String?,
    );
  }

  final String sourceType;
  final String? sourceId;

  Map<String, dynamic> toJson() => {
    'source_type': sourceType,
    'source_id': sourceId,
  };
}

class FindingCapaRef {
  const FindingCapaRef({
    required this.id,
    required this.actionNo,
    required this.title,
    required this.status,
    this.dueDate,
  });

  factory FindingCapaRef.fromJson(Map<String, dynamic> json) {
    return FindingCapaRef(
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

class FindingDetail {
  const FindingDetail({
    required this.summary,
    required this.actions,
    this.description,
    this.conditionFound,
    this.criteria,
    this.causeSummary,
    this.impact,
    this.recommendation,
    this.assignment,
    this.sources = const [],
    this.correctiveActions = const [],
  });

  factory FindingDetail.fromJson(Map<String, dynamic> json) {
    final details = json['details'];
    final row = details is Map ? Map<String, dynamic>.from(details) : null;
    final assignment = json['assignment'];
    return FindingDetail(
      summary: Finding.fromJson(json),
      actions: _list(json['actions'], WorkflowAction.fromJson),
      description: row?['description'] as String?,
      conditionFound: row?['condition_found'] as String?,
      criteria: row?['criteria'] as String?,
      causeSummary: row?['cause_summary'] as String?,
      impact: row?['impact'] as String?,
      recommendation: row?['recommendation'] as String?,
      assignment: assignment is Map
          ? FindingAssignmentRef.fromJson(Map<String, dynamic>.from(assignment))
          : null,
      sources: _list(json['sources'], FindingSourceRef.fromJson),
      correctiveActions: _list(
        json['corrective_actions'],
        FindingCapaRef.fromJson,
      ),
    );
  }

  final Finding summary;
  final List<WorkflowAction> actions;
  final String? description;
  final String? conditionFound;
  final String? criteria;
  final String? causeSummary;
  final String? impact;
  final String? recommendation;
  final FindingAssignmentRef? assignment;
  final List<FindingSourceRef> sources;
  final List<FindingCapaRef> correctiveActions;

  String get id => summary.id;

  bool get canAddCapa => _capaAcceptingStatuses.contains(summary.status);

  bool get isEditable => _editableStatuses.contains(summary.status);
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

DateTime? _date(Object? value) {
  if (value == null) {
    return null;
  }
  return DateTime.tryParse('$value');
}
