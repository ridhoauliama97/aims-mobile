class CapaSummary {
  const CapaSummary({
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
  });

  factory CapaSummary.fromJson(Map<String, dynamic> json) {
    return CapaSummary(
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
  };
}

DateTime? _date(Object? value) {
  if (value == null) {
    return null;
  }
  return DateTime.tryParse('$value');
}
