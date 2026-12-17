import 'five_s_item.dart';
import 'five_s_schedule.dart';

class FiveSDomain {
  const FiveSDomain({
    required this.id,
    required this.code,
    required this.name,
    required this.sequenceNo,
  });

  factory FiveSDomain.fromJson(Map<String, dynamic> json) {
    return FiveSDomain(
      id: json['id'] as String,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      sequenceNo: json['sequence_no'] as int? ?? 0,
    );
  }

  final String id;
  final String code;
  final String name;
  final int sequenceNo;

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'sequence_no': sequenceNo,
  };
}

class FiveSDomainScore {
  const FiveSDomainScore({required this.fiveSDomainId, required this.score});

  factory FiveSDomainScore.fromJson(Map<String, dynamic> json) {
    return FiveSDomainScore(
      fiveSDomainId: json['five_s_domain_id'] as String? ?? '',
      score: _double(json['score']),
    );
  }

  final String fiveSDomainId;
  final double? score;

  Map<String, dynamic> toJson() => {
    'five_s_domain_id': fiveSDomainId,
    'score': score,
  };
}

class FiveSAssessment {
  const FiveSAssessment({
    required this.id,
    required this.assessmentNo,
    required this.status,
    required this.totalScore,
    required this.fiveSScheduleId,
    required this.completedAt,
    required this.patrol,
    required this.domains,
    required this.scores,
    required this.items,
    required this.assessmentObjective,
    required this.successCriteria,
    required this.evidenceExpectation,
    required this.riskContext,
    this.assessedAt,
    this.verificationSummary,
    this.effectivenessResult,
    this.verifiedBy,
    this.verifiedAt,
  });

  factory FiveSAssessment.fromJson(Map<String, dynamic> json) {
    final patrol = json['patrol'];
    return FiveSAssessment(
      id: json['id'] as String,
      assessmentNo: json['assessment_no'] as String? ?? '',
      status: json['status'] as String? ?? '',
      totalScore: _double(json['total_score']),
      fiveSScheduleId: json['five_s_schedule_id'] as String?,
      completedAt: _date(json['completed_at']),
      patrol: patrol is Map
          ? FiveSPatrolRef.fromJson(Map<String, dynamic>.from(patrol))
          : null,
      domains: _list(json['domains'], FiveSDomain.fromJson),
      scores: _list(json['scores'], FiveSDomainScore.fromJson),
      items: _list(json['items'], FiveSItem.fromJson),
      assessmentObjective: json['assessment_objective'] as String?,
      successCriteria: json['success_criteria'] as String?,
      evidenceExpectation: json['evidence_expectation'] as String?,
      riskContext: json['risk_context'] as String?,
      assessedAt: _date(json['assessed_at']),
      verificationSummary: json['verification_summary'] as String?,
      effectivenessResult: json['effectiveness_result'] as String?,
      verifiedBy: json['verified_by'] as String?,
      verifiedAt: _date(json['verified_at']),
    );
  }

  final String id;
  final String assessmentNo;
  final String status;
  final double? totalScore;
  final String? fiveSScheduleId;
  final DateTime? completedAt;
  final FiveSPatrolRef? patrol;
  final List<FiveSDomain> domains;
  final List<FiveSDomainScore> scores;
  final List<FiveSItem> items;
  final String? assessmentObjective;
  final String? successCriteria;
  final String? evidenceExpectation;
  final String? riskContext;
  final DateTime? assessedAt;
  final String? verificationSummary;
  final String? effectivenessResult;
  final String? verifiedBy;
  final DateTime? verifiedAt;

  FiveSAssessment withItem(FiveSItem item) {
    return FiveSAssessment(
      id: id,
      assessmentNo: assessmentNo,
      status: status,
      totalScore: totalScore,
      fiveSScheduleId: fiveSScheduleId,
      completedAt: completedAt,
      patrol: patrol,
      domains: domains,
      scores: scores,
      items: items
          .map((current) => current.id == item.id ? item : current)
          .toList(growable: false),
      assessmentObjective: assessmentObjective,
      successCriteria: successCriteria,
      evidenceExpectation: evidenceExpectation,
      riskContext: riskContext,
      assessedAt: assessedAt,
      verificationSummary: verificationSummary,
      effectivenessResult: effectivenessResult,
      verifiedBy: verifiedBy,
      verifiedAt: verifiedAt,
    );
  }

  FiveSAssessment withEvidenceCount(String itemId, int count) {
    return FiveSAssessment(
      id: id,
      assessmentNo: assessmentNo,
      status: status,
      totalScore: totalScore,
      fiveSScheduleId: fiveSScheduleId,
      completedAt: completedAt,
      patrol: patrol,
      domains: domains,
      scores: scores,
      items: items
          .map(
            (item) =>
                item.id == itemId ? item.copyWith(evidenceCount: count) : item,
          )
          .toList(growable: false),
      assessmentObjective: assessmentObjective,
      successCriteria: successCriteria,
      evidenceExpectation: evidenceExpectation,
      riskContext: riskContext,
      assessedAt: assessedAt,
      verificationSummary: verificationSummary,
      effectivenessResult: effectivenessResult,
      verifiedBy: verifiedBy,
      verifiedAt: verifiedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'assessment_no': assessmentNo,
    'status': status,
    'total_score': totalScore,
    'five_s_schedule_id': fiveSScheduleId,
    'completed_at': completedAt?.toIso8601String(),
    'patrol': patrol?.toJson(),
    'domains': domains.map((domain) => domain.toJson()).toList(),
    'scores': scores.map((score) => score.toJson()).toList(),
    'items': items.map((item) => item.toJson()).toList(),
    'assessment_objective': assessmentObjective,
    'success_criteria': successCriteria,
    'evidence_expectation': evidenceExpectation,
    'risk_context': riskContext,
    'assessed_at': assessedAt?.toIso8601String(),
    'verification_summary': verificationSummary,
    'effectiveness_result': effectivenessResult,
    'verified_by': verifiedBy,
    'verified_at': verifiedAt?.toIso8601String(),
  };
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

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
