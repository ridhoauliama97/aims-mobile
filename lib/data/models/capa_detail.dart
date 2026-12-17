import 'capa_summary.dart';
import 'workflow_action.dart';

const capaEditableStatuses = {
  'open',
  'root_cause_analysis',
  'action_planned',
  'implementation',
  'rejected',
};

class CapaDetail {
  const CapaDetail({
    required this.id,
    required this.actionNo,
    required this.findingId,
    required this.title,
    required this.description,
    required this.status,
    required this.actionType,
    required this.plannedStart,
    required this.dueDate,
    required this.completedAt,
    required this.effectivenessReviewRequired,
    required this.finding,
    required this.assignment,
    required this.rootCauses,
    required this.verifications,
    required this.effectivenessReviews,
    required this.dueDateHistory,
    required this.actions,
  });

  factory CapaDetail.fromJson(Map<String, dynamic> json) {
    final finding = json['finding'];
    final assignment = json['assignment'];
    return CapaDetail(
      id: json['id'] as String,
      actionNo: json['action_no'] as String? ?? '',
      findingId: json['finding_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      status: json['status'] as String? ?? '',
      actionType: json['action_type'] as String?,
      plannedStart: _date(json['planned_start']),
      dueDate: _date(json['due_date']),
      completedAt: _date(json['completed_at']),
      effectivenessReviewRequired:
          json['effectiveness_review_required'] as bool? ?? false,
      finding: finding is Map
          ? CapaFindingRef.fromJson(Map<String, dynamic>.from(finding))
          : null,
      assignment: assignment is Map
          ? CapaAssignment.fromJson(Map<String, dynamic>.from(assignment))
          : null,
      rootCauses: _list(json['root_causes'], CapaRootCause.fromJson),
      verifications: _list(json['verifications'], CapaVerification.fromJson),
      effectivenessReviews: _list(
        json['effectiveness_reviews'],
        CapaEffectivenessReview.fromJson,
      ),
      dueDateHistory: _list(
        json['due_date_history'],
        CapaDueDateChange.fromJson,
      ),
      actions: _list(json['actions'], WorkflowAction.fromJson),
    );
  }

  final String id;
  final String actionNo;
  final String findingId;
  final String title;
  final String? description;
  final String status;
  final String? actionType;
  final DateTime? plannedStart;
  final DateTime? dueDate;
  final DateTime? completedAt;
  final bool effectivenessReviewRequired;
  final CapaFindingRef? finding;
  final CapaAssignment? assignment;
  final List<CapaRootCause> rootCauses;
  final List<CapaVerification> verifications;
  final List<CapaEffectivenessReview> effectivenessReviews;
  final List<CapaDueDateChange> dueDateHistory;
  final List<WorkflowAction> actions;

  bool get isEditable => capaEditableStatuses.contains(status);
  bool get canBeginVerification =>
      actions.any((action) => action.actionCode == 'begin_verification');
  bool get canCancel => actions.any((action) => action.actionCode == 'cancel');
  bool get canClose => actions.any((action) => action.actionCode == 'close');
  bool get canReject => actions.any((action) => action.actionCode == 'reject');
  bool get hasEffectiveReview =>
      effectivenessReviews.any((review) => review.isEffective == true);

  CapaDetail mergeSummary(CapaSummary row) {
    return CapaDetail(
      id: id,
      actionNo: row.actionNo,
      findingId: findingId,
      title: row.title,
      description: row.description,
      status: row.status,
      actionType: row.actionType,
      plannedStart: row.plannedStart,
      dueDate: row.dueDate,
      completedAt: row.completedAt,
      effectivenessReviewRequired: row.effectivenessReviewRequired,
      finding: finding,
      assignment: assignment,
      rootCauses: rootCauses,
      verifications: verifications,
      effectivenessReviews: effectivenessReviews,
      dueDateHistory: dueDateHistory,
      actions: actions,
    );
  }

  CapaDetail withEffectivenessReview(CapaEffectivenessReview review) {
    return CapaDetail(
      id: id,
      actionNo: actionNo,
      findingId: findingId,
      title: title,
      description: description,
      status: status,
      actionType: actionType,
      plannedStart: plannedStart,
      dueDate: dueDate,
      completedAt: completedAt,
      effectivenessReviewRequired: effectivenessReviewRequired,
      finding: finding,
      assignment: assignment,
      rootCauses: rootCauses,
      verifications: verifications,
      effectivenessReviews: [...effectivenessReviews, review],
      dueDateHistory: dueDateHistory,
      actions: actions,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'action_no': actionNo,
    'finding_id': findingId,
    'title': title,
    'description': description,
    'status': status,
    'action_type': actionType,
    'planned_start': plannedStart?.toIso8601String(),
    'due_date': dueDate?.toIso8601String(),
    'completed_at': completedAt?.toIso8601String(),
    'effectiveness_review_required': effectivenessReviewRequired,
    'finding': finding?.toJson(),
    'assignment': assignment?.toJson(),
    'root_causes': rootCauses.map((row) => row.toJson()).toList(),
    'verifications': verifications.map((row) => row.toJson()).toList(),
    'effectiveness_reviews': effectivenessReviews
        .map((row) => row.toJson())
        .toList(),
    'due_date_history': dueDateHistory.map((row) => row.toJson()).toList(),
    'actions': actions.map((row) => row.toJson()).toList(),
  };
}

class CapaFindingRef {
  const CapaFindingRef({
    required this.id,
    required this.findingNo,
    required this.title,
    required this.status,
  });

  factory CapaFindingRef.fromJson(Map<String, dynamic> json) {
    return CapaFindingRef(
      id: json['id'] as String,
      findingNo: json['finding_no'] as String?,
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }

  final String id;
  final String? findingNo;
  final String title;
  final String status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'finding_no': findingNo,
    'title': title,
    'status': status,
  };
}

class CapaAssignment {
  const CapaAssignment({required this.assigneeUserId, required this.assigneeEmployeeId});

  factory CapaAssignment.fromJson(Map<String, dynamic> json) {
    return CapaAssignment(
      assigneeUserId: json['assignee_user_id'] as String?,
      assigneeEmployeeId: json['assignee_employee_id'] as String?,
    );
  }

  final String? assigneeUserId;
  final String? assigneeEmployeeId;

  Map<String, dynamic> toJson() => {
    'assignee_user_id': assigneeUserId,
    'assignee_employee_id': assigneeEmployeeId,
  };
}

class CapaRootCause {
  const CapaRootCause({
    required this.id,
    required this.method,
    required this.causeDescription,
    required this.isPrimary,
    required this.sequenceNo,
  });

  factory CapaRootCause.fromJson(Map<String, dynamic> json) {
    return CapaRootCause(
      id: json['id'] as String,
      method: json['method'] as String?,
      causeDescription: json['cause_description'] as String? ?? '',
      isPrimary: json['is_primary'] as bool? ?? false,
      sequenceNo: json['sequence_no'] as int?,
    );
  }

  final String id;
  final String? method;
  final String causeDescription;
  final bool isPrimary;
  final int? sequenceNo;

  Map<String, dynamic> toJson() => {
    'id': id,
    'method': method,
    'cause_description': causeDescription,
    'is_primary': isPrimary,
    'sequence_no': sequenceNo,
  };
}

class CapaVerification {
  const CapaVerification({
    required this.id,
    required this.decision,
    required this.comment,
    required this.verifierUserId,
    required this.verifiedAt,
  });

  factory CapaVerification.fromJson(Map<String, dynamic> json) {
    return CapaVerification(
      id: json['id'] as String,
      decision: json['decision'] as String?,
      comment: json['comment'] as String?,
      verifierUserId: json['verifier_user_id'] as String? ?? '',
      verifiedAt: _date(json['verified_at']),
    );
  }

  final String id;
  final String? decision;
  final String? comment;
  final String verifierUserId;
  final DateTime? verifiedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'decision': decision,
    'comment': comment,
    'verifier_user_id': verifierUserId,
    'verified_at': verifiedAt?.toIso8601String(),
  };
}

class CapaEffectivenessReview {
  const CapaEffectivenessReview({
    required this.id,
    required this.isEffective,
    required this.comment,
    required this.reviewerUserId,
    required this.reviewedAt,
  });

  factory CapaEffectivenessReview.fromJson(Map<String, dynamic> json) {
    return CapaEffectivenessReview(
      id: json['id'] as String,
      isEffective: json['is_effective'] as bool?,
      comment: json['comment'] as String?,
      reviewerUserId: json['reviewer_user_id'] as String?,
      reviewedAt: _date(json['reviewed_at']),
    );
  }

  final String id;
  final bool? isEffective;
  final String? comment;
  final String? reviewerUserId;
  final DateTime? reviewedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'is_effective': isEffective,
    'comment': comment,
    'reviewer_user_id': reviewerUserId,
    'reviewed_at': reviewedAt?.toIso8601String(),
  };
}

class CapaDueDateChange {
  const CapaDueDateChange({
    required this.id,
    required this.previousDueDate,
    required this.newDueDate,
    required this.reason,
    required this.changedAt,
  });

  factory CapaDueDateChange.fromJson(Map<String, dynamic> json) {
    return CapaDueDateChange(
      id: json['id'] as String,
      previousDueDate: _date(json['previous_due_date']),
      newDueDate: _date(json['new_due_date']),
      reason: json['reason'] as String? ?? '',
      changedAt: _date(json['changed_at']),
    );
  }

  final String id;
  final DateTime? previousDueDate;
  final DateTime? newDueDate;
  final String reason;
  final DateTime? changedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'previous_due_date': previousDueDate?.toIso8601String(),
    'new_due_date': newDueDate?.toIso8601String(),
    'reason': reason,
    'changed_at': changedAt?.toIso8601String(),
  };
}

class CapaFieldUpdate {
  CapaFieldUpdate._(this._fields);

  CapaFieldUpdate.title(String? value) : this._({'title': value});
  CapaFieldUpdate.description(String? value) : this._({'description': value});
  CapaFieldUpdate.actionType(String? value) : this._({'action_type': value});
  CapaFieldUpdate.plannedStart(DateTime? value)
    : this._({'planned_start': value == null ? null : _dateOnly(value)});
  CapaFieldUpdate.effectivenessReviewRequired(bool value)
    : this._({'effectiveness_review_required': value});

  final Map<String, dynamic> _fields;

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(_fields);

  CapaDetail applyTo(CapaDetail detail) {
    return CapaDetail(
      id: detail.id,
      actionNo: detail.actionNo,
      findingId: detail.findingId,
      title: _fields.containsKey('title')
          ? (_fields['title'] as String? ?? detail.title)
          : detail.title,
      description: _fields.containsKey('description')
          ? _fields['description'] as String?
          : detail.description,
      status: detail.status,
      actionType: _fields.containsKey('action_type')
          ? _fields['action_type'] as String?
          : detail.actionType,
      plannedStart: _fields.containsKey('planned_start')
          ? _date(_fields['planned_start'])
          : detail.plannedStart,
      dueDate: detail.dueDate,
      completedAt: detail.completedAt,
      effectivenessReviewRequired:
          _fields.containsKey('effectiveness_review_required')
          ? (_fields['effectiveness_review_required'] as bool? ??
                detail.effectivenessReviewRequired)
          : detail.effectivenessReviewRequired,
      finding: detail.finding,
      assignment: detail.assignment,
      rootCauses: detail.rootCauses,
      verifications: detail.verifications,
      effectivenessReviews: detail.effectivenessReviews,
      dueDateHistory: detail.dueDateHistory,
      actions: detail.actions,
    );
  }
}

List<T> _list<T>(Object? value, T Function(Map<String, dynamic>) parse) {
  return (value as List? ?? const [])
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

String _dateOnly(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
