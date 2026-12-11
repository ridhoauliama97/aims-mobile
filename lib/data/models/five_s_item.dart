class FiveSCriterion {
  const FiveSCriterion({
    required this.criterionNo,
    required this.description,
    required this.maxScore,
    required this.weight,
    required this.isRequired,
    required this.evidenceRequired,
    required this.acceptanceCriteria,
    required this.evidenceGuidance,
  });

  factory FiveSCriterion.fromJson(Map<String, dynamic> json) {
    return FiveSCriterion(
      criterionNo: json['criterion_no'] as String?,
      description: json['description'] as String? ?? '',
      maxScore: _double(json['max_score']),
      weight: _double(json['weight']),
      isRequired: json['is_required'] as bool? ?? false,
      evidenceRequired: json['evidence_required'] as bool? ?? false,
      acceptanceCriteria: json['acceptance_criteria'] as String?,
      evidenceGuidance: json['evidence_guidance'] as String?,
    );
  }

  final String? criterionNo;
  final String description;
  final double? maxScore;
  final double? weight;
  final bool isRequired;
  final bool evidenceRequired;
  final String? acceptanceCriteria;
  final String? evidenceGuidance;

  Map<String, dynamic> toJson() => {
    'criterion_no': criterionNo,
    'description': description,
    'max_score': maxScore,
    'weight': weight,
    'is_required': isRequired,
    'evidence_required': evidenceRequired,
    'acceptance_criteria': acceptanceCriteria,
    'evidence_guidance': evidenceGuidance,
  };
}

class FiveSFindingRef {
  const FiveSFindingRef({
    required this.id,
    required this.findingNo,
    required this.status,
  });

  factory FiveSFindingRef.fromJson(Map<String, dynamic> json) {
    return FiveSFindingRef(
      id: json['id'] as String,
      findingNo: json['finding_no'] as String?,
      status: json['status'] as String? ?? '',
    );
  }

  final String id;
  final String? findingNo;
  final String status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'finding_no': findingNo,
    'status': status,
  };
}

class FiveSItem {
  const FiveSItem({
    required this.id,
    required this.domainId,
    required this.criterion,
    required this.score,
    required this.isGap,
    required this.remarks,
    required this.conformityResult,
    required this.applicabilityJustification,
    required this.objectiveEvidenceSummary,
    required this.evidenceCount,
    required this.finding,
  });

  factory FiveSItem.fromJson(Map<String, dynamic> json) {
    final criterion = json['criterion'];
    final finding = json['finding'];
    return FiveSItem(
      id: json['id'] as String,
      domainId: json['domain_id'] as String?,
      criterion: criterion is Map
          ? FiveSCriterion.fromJson(Map<String, dynamic>.from(criterion))
          : const FiveSCriterion(
              criterionNo: null,
              description: '',
              maxScore: null,
              weight: null,
              isRequired: false,
              evidenceRequired: false,
              acceptanceCriteria: null,
              evidenceGuidance: null,
            ),
      score: _double(json['score']),
      isGap: json['is_gap'] as bool? ?? false,
      remarks: json['remarks'] as String?,
      conformityResult: json['conformity_result'] as String?,
      applicabilityJustification: json['applicability_justification'] as String?,
      objectiveEvidenceSummary: json['objective_evidence_summary'] as String?,
      evidenceCount: json['evidence_count'] as int? ?? 0,
      finding: finding is Map
          ? FiveSFindingRef.fromJson(Map<String, dynamic>.from(finding))
          : null,
    );
  }

  final String id;
  final String? domainId;
  final FiveSCriterion criterion;
  final double? score;
  final bool isGap;
  final String? remarks;
  final String? conformityResult;
  final String? applicabilityJustification;
  final String? objectiveEvidenceSummary;
  final int evidenceCount;
  final FiveSFindingRef? finding;

  FiveSItem copyWith({
    double? score,
    bool clearScore = false,
    bool? isGap,
    String? remarks,
    bool clearRemarks = false,
    String? conformityResult,
    bool clearConformity = false,
    String? applicabilityJustification,
    bool clearApplicability = false,
    String? objectiveEvidenceSummary,
    bool clearEvidenceSummary = false,
    int? evidenceCount,
    FiveSFindingRef? finding,
  }) {
    return FiveSItem(
      id: id,
      domainId: domainId,
      criterion: criterion,
      score: clearScore ? null : (score ?? this.score),
      isGap: isGap ?? this.isGap,
      remarks: clearRemarks ? null : (remarks ?? this.remarks),
      conformityResult: clearConformity ? null : (conformityResult ?? this.conformityResult),
      applicabilityJustification: clearApplicability
          ? null
          : (applicabilityJustification ?? this.applicabilityJustification),
      objectiveEvidenceSummary: clearEvidenceSummary
          ? null
          : (objectiveEvidenceSummary ?? this.objectiveEvidenceSummary),
      evidenceCount: evidenceCount ?? this.evidenceCount,
      finding: finding ?? this.finding,
    );
  }

  FiveSItem mergePatch(FiveSItem patch) {
    return FiveSItem(
      id: id,
      domainId: domainId,
      criterion: criterion,
      score: patch.score,
      isGap: patch.isGap,
      remarks: patch.remarks,
      conformityResult: patch.conformityResult,
      applicabilityJustification: patch.applicabilityJustification,
      objectiveEvidenceSummary: patch.objectiveEvidenceSummary,
      evidenceCount: evidenceCount,
      finding: finding,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'domain_id': domainId,
    'criterion': criterion.toJson(),
    'score': score,
    'is_gap': isGap,
    'remarks': remarks,
    'conformity_result': conformityResult,
    'applicability_justification': applicabilityJustification,
    'objective_evidence_summary': objectiveEvidenceSummary,
    'evidence_count': evidenceCount,
    'finding': finding?.toJson(),
  };
}

class FiveSItemUpdate {
  FiveSItemUpdate._(this._fields);

  FiveSItemUpdate.score(double? value) : this._({'score': value});
  FiveSItemUpdate.remarks(String? value) : this._({'remarks': value});
  FiveSItemUpdate.conformity(String? value) : this._({'conformity_result': value});
  FiveSItemUpdate.applicability(String? value)
    : this._({'applicability_justification': value});
  FiveSItemUpdate.evidenceSummary(String? value)
    : this._({'objective_evidence_summary': value});

  final Map<String, dynamic> _fields;

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(_fields);

  bool get isEmpty => _fields.isEmpty;

  FiveSItemUpdate merge(FiveSItemUpdate other) =>
      FiveSItemUpdate._({..._fields, ...other._fields});

  FiveSItem applyTo(FiveSItem item) {
    return FiveSItem(
      id: item.id,
      domainId: item.domainId,
      criterion: item.criterion,
      score: _fields.containsKey('score') ? _fields['score'] as double? : item.score,
      isGap: item.isGap,
      remarks: _fields.containsKey('remarks') ? _fields['remarks'] as String? : item.remarks,
      conformityResult: _fields.containsKey('conformity_result')
          ? _fields['conformity_result'] as String?
          : item.conformityResult,
      applicabilityJustification: _fields.containsKey('applicability_justification')
          ? _fields['applicability_justification'] as String?
          : item.applicabilityJustification,
      objectiveEvidenceSummary: _fields.containsKey('objective_evidence_summary')
          ? _fields['objective_evidence_summary'] as String?
          : item.objectiveEvidenceSummary,
      evidenceCount: item.evidenceCount,
      finding: item.finding,
    );
  }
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
