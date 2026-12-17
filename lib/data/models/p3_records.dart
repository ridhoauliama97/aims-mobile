class CoachingFollowup {
  const CoachingFollowup({
    required this.id,
    required this.description,
    required this.dueDate,
    required this.status,
    required this.completedAt,
  });

  factory CoachingFollowup.fromJson(Map<String, dynamic> json) {
    return CoachingFollowup(
      id: json['id'] as String? ?? '',
      description: json['description'] as String? ?? '',
      dueDate: _date(json['due_date']),
      status: json['status'] as String? ?? '',
      completedAt: _date(json['completed_at']),
    );
  }

  final String id;
  final String description;
  final DateTime? dueDate;
  final String status;
  final DateTime? completedAt;

  bool get isOpen => status != 'done';
}

class CoachingRecord {
  const CoachingRecord({
    required this.id,
    required this.coachingNo,
    required this.coachEmployeeId,
    required this.coachingType,
    required this.p3AssessmentId,
    required this.coachedAt,
    required this.topic,
    required this.notes,
    required this.organizationUnitId,
    required this.status,
    this.followups = const [],
  });

  factory CoachingRecord.fromJson(Map<String, dynamic> json) {
    final rawFollowups = json['followups'] as List? ?? const [];
    return CoachingRecord(
      id: json['id'] as String? ?? '',
      coachingNo: json['coaching_no'] as String? ?? '',
      coachEmployeeId: json['coach_employee_id'] as String? ?? '',
      coachingType: json['coaching_type'] as String?,
      p3AssessmentId: json['p3_assessment_id'] as String?,
      coachedAt: _date(json['coached_at']),
      topic: json['topic'] as String?,
      notes: json['notes'] as String?,
      organizationUnitId: json['organization_unit_id'] as String?,
      status: json['status'] as String? ?? '',
      followups: rawFollowups
          .whereType<Map>()
          .map(
            (row) =>
                CoachingFollowup.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList(growable: false),
    );
  }

  final String id;
  final String coachingNo;
  final String coachEmployeeId;
  final String? coachingType;
  final String? p3AssessmentId;
  final DateTime? coachedAt;
  final String? topic;
  final String? notes;
  final String? organizationUnitId;
  final String status;
  final List<CoachingFollowup> followups;
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
