class AuditExecution {
  const AuditExecution({
    required this.id,
    required this.executionNo,
    required this.status,
    required this.plan,
    required this.items,
  });

  factory AuditExecution.fromJson(Map<String, dynamic> json) {
    final plan = json['plan'];
    return AuditExecution(
      id: json['id'] as String,
      executionNo: json['execution_no'] as String?,
      status: json['status'] as String? ?? '',
      plan: plan is Map
          ? AuditExecutionPlanRef.fromJson(Map<String, dynamic>.from(plan))
          : const AuditExecutionPlanRef(id: '', planNo: '', title: '', status: ''),
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map((row) => AuditExecutionItem.fromJson(Map<String, dynamic>.from(row)))
          .toList(growable: false),
    );
  }

  final String id;
  final String? executionNo;
  final String status;
  final AuditExecutionPlanRef plan;
  final List<AuditExecutionItem> items;

  AuditExecution withResponse(String itemId, AuditResponse response) {
    return AuditExecution(
      id: id,
      executionNo: executionNo,
      status: status,
      plan: plan,
      items: items
          .map((item) => item.id == itemId ? item.copyWith(response: response) : item)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'execution_no': executionNo,
    'status': status,
    'plan': plan.toJson(),
    'items': items.map((item) => item.toJson()).toList(),
  };
}

class AuditExecutionPlanRef {
  const AuditExecutionPlanRef({
    required this.id,
    required this.planNo,
    required this.title,
    required this.status,
  });

  factory AuditExecutionPlanRef.fromJson(Map<String, dynamic> json) {
    return AuditExecutionPlanRef(
      id: json['id'] as String? ?? '',
      planNo: json['plan_no'] as String? ?? '',
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }

  final String id;
  final String planNo;
  final String title;
  final String status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'plan_no': planNo,
    'title': title,
    'status': status,
  };
}

class AuditExecutionItem {
  const AuditExecutionItem({
    required this.id,
    required this.itemNo,
    required this.sectionTitle,
    required this.questionText,
    required this.guidance,
    required this.response,
    required this.evidenceCount,
    required this.finding,
  });

  factory AuditExecutionItem.fromJson(Map<String, dynamic> json) {
    final response = json['response'];
    final finding = json['finding'];
    return AuditExecutionItem(
      id: json['id'] as String,
      itemNo: json['item_no'] as String?,
      sectionTitle: json['section_title'] as String?,
      questionText: json['question_text'] as String? ?? '',
      guidance: json['guidance'] as String?,
      response: response is Map
          ? AuditResponse.fromJson(Map<String, dynamic>.from(response))
          : null,
      evidenceCount: json['evidence_count'] as int? ?? 0,
      finding: finding is Map
          ? AuditFindingRef.fromJson(Map<String, dynamic>.from(finding))
          : null,
    );
  }

  final String id;
  final String? itemNo;
  final String? sectionTitle;
  final String questionText;
  final String? guidance;
  final AuditResponse? response;
  final int evidenceCount;
  final AuditFindingRef? finding;

  AuditExecutionItem copyWith({
    AuditResponse? response,
    bool clearResponse = false,
    int? evidenceCount,
    AuditFindingRef? finding,
  }) {
    return AuditExecutionItem(
      id: id,
      itemNo: itemNo,
      sectionTitle: sectionTitle,
      questionText: questionText,
      guidance: guidance,
      response: clearResponse ? null : (response ?? this.response),
      evidenceCount: evidenceCount ?? this.evidenceCount,
      finding: finding ?? this.finding,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'item_no': itemNo,
    'section_title': sectionTitle,
    'question_text': questionText,
    'guidance': guidance,
    'response': response?.toJson(),
    'evidence_count': evidenceCount,
    'finding': finding?.toJson(),
  };
}

class AuditResponse {
  const AuditResponse({
    required this.id,
    required this.response,
    required this.remarks,
    required this.respondedAt,
    this.findingId,
  });

  factory AuditResponse.fromJson(Map<String, dynamic> json) {
    return AuditResponse(
      id: json['id'] as String,
      response: json['response'] as String? ?? '',
      remarks: json['remarks'] as String?,
      respondedAt: json['responded_at'] as String?,
      findingId: json['finding_id'] as String?,
    );
  }

  final String id;
  final String response;
  final String? remarks;
  final String? respondedAt;
  final String? findingId;

  AuditResponse copyWith({
    String? response,
    String? remarks,
    bool clearRemarks = false,
    String? respondedAt,
  }) {
    return AuditResponse(
      id: id,
      response: response ?? this.response,
      remarks: clearRemarks ? null : (remarks ?? this.remarks),
      respondedAt: respondedAt ?? this.respondedAt,
      findingId: findingId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'response': response,
    'remarks': remarks,
    'responded_at': respondedAt,
    'finding_id': findingId,
  };
}

class AuditFindingRef {
  const AuditFindingRef({
    required this.id,
    required this.findingNo,
    required this.status,
    required this.title,
  });

  factory AuditFindingRef.fromJson(Map<String, dynamic> json) {
    return AuditFindingRef(
      id: json['id'] as String,
      findingNo: json['finding_no'] as String?,
      status: json['status'] as String? ?? '',
      title: json['title'] as String? ?? '',
    );
  }

  final String id;
  final String? findingNo;
  final String status;
  final String title;

  Map<String, dynamic> toJson() => {
    'id': id,
    'finding_no': findingNo,
    'status': status,
    'title': title,
  };
}

extension AuditExecutionResponseClear on AuditExecution {
  AuditExecution withoutResponse(String itemId) {
    return AuditExecution(
      id: id,
      executionNo: executionNo,
      status: status,
      plan: plan,
      items: items
          .map(
            (item) => item.id == itemId ? item.copyWith(clearResponse: true) : item,
          )
          .toList(growable: false),
    );
  }
}

extension AuditExecutionFinding on AuditExecution {
  AuditExecution withFinding(String itemId, AuditFindingRef finding) {
    return AuditExecution(
      id: id,
      executionNo: executionNo,
      status: status,
      plan: plan,
      items: items
          .map((item) => item.id == itemId ? item.copyWith(finding: finding) : item)
          .toList(growable: false),
    );
  }
}

extension AuditExecutionEvidence on AuditExecution {
  AuditExecution withEvidenceCount(String itemId, int count) {
    return AuditExecution(
      id: id,
      executionNo: executionNo,
      status: status,
      plan: plan,
      items: items
          .map((item) => item.id == itemId ? item.copyWith(evidenceCount: count) : item)
          .toList(growable: false),
    );
  }
}
