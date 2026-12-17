class Finding {
  const Finding({
    required this.id,
    required this.findingNo,
    required this.status,
    required this.title,
    this.dueDate,
    this.sourceModule,
    this.findingTypeId,
    this.findingClassificationId,
  });

  factory Finding.fromJson(Map<String, dynamic> json) {
    return Finding(
      id: json['id'] as String,
      findingNo: json['finding_no'] as String? ?? json['code'] as String?,
      status: json['status'] as String? ?? '',
      title: json['title'] as String? ?? '',
      dueDate: _date(json['due_date']),
      sourceModule: json['source_module'] as String?,
      findingTypeId: json['finding_type_id'] as String?,
      findingClassificationId: json['finding_classification_id'] as String?,
    );
  }

  final String id;
  final String? findingNo;
  final String status;
  final String title;
  final DateTime? dueDate;
  final String? sourceModule;
  final String? findingTypeId;
  final String? findingClassificationId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'finding_no': findingNo,
    'status': status,
    'title': title,
    'due_date': dueDate?.toIso8601String(),
    'source_module': sourceModule,
    'finding_type_id': findingTypeId,
    'finding_classification_id': findingClassificationId,
  };
}

DateTime? _date(Object? value) {
  if (value is String) {
    return DateTime.tryParse(value);
  }
  return null;
}

class FindingDraft {
  const FindingDraft({
    this.title,
    this.description,
    this.organizationUnitId,
    this.auditPlanId,
    this.findingTypeId,
    this.findingClassificationId,
    this.conditionFound,
    this.criteria,
    this.causeSummary,
    this.impact,
    this.recommendation,
    this.dueDate,
  });

  factory FindingDraft.fromJson(Map<String, dynamic> json) {
    return FindingDraft(
      title: json['title'] as String?,
      description: json['description'] as String?,
      organizationUnitId: json['organization_unit_id'] as String?,
      auditPlanId: json['audit_plan_id'] as String?,
      findingTypeId: json['finding_type_id'] as String?,
      findingClassificationId: json['finding_classification_id'] as String?,
      conditionFound: json['condition_found'] as String?,
      criteria: json['criteria'] as String?,
      causeSummary: json['cause_summary'] as String?,
      impact: json['impact'] as String?,
      recommendation: json['recommendation'] as String?,
      dueDate: json['due_date'] as String?,
    );
  }

  final String? title;
  final String? description;
  final String? organizationUnitId;
  final String? auditPlanId;
  final String? findingTypeId;
  final String? findingClassificationId;
  final String? conditionFound;
  final String? criteria;
  final String? causeSummary;
  final String? impact;
  final String? recommendation;
  final String? dueDate;

  Map<String, dynamic> toJson() {
    final result = <String, dynamic>{};
    void add(String key, String? value) {
      if (value != null && value.trim().isNotEmpty) {
        result[key] = value.trim();
      }
    }

    add('title', title);
    add('description', description);
    add('organization_unit_id', organizationUnitId);
    add('audit_plan_id', auditPlanId);
    add('finding_type_id', findingTypeId);
    add('finding_classification_id', findingClassificationId);
    add('condition_found', conditionFound);
    add('criteria', criteria);
    add('cause_summary', causeSummary);
    add('impact', impact);
    add('recommendation', recommendation);
    add('due_date', dueDate);
    return result;
  }
}
