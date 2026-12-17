import 'p3_item.dart';

class P3Assessment {
  const P3Assessment({
    required this.id,
    required this.assessmentNo,
    required this.status,
    required this.totalScore,
    required this.scheduleId,
    required this.leaderEmployeeId,
    required this.templateVersionId,
    required this.assessedAt,
    required this.submittedAt,
    required this.assessmentObjective,
    required this.successCriteria,
    required this.evidenceExpectation,
    required this.riskContext,
    required this.domains,
    required this.scores,
    required this.items,
    this.assessedBy,
    this.verificationSummary,
    this.effectivenessResult,
    this.verifiedBy,
    this.verifiedAt,
  });

  factory P3Assessment.fromJson(Map<String, dynamic> json) {
    return P3Assessment(
      id: json['id'] as String,
      assessmentNo: json['assessment_no'] as String? ?? '',
      status: json['status'] as String? ?? '',
      totalScore: _double(json['total_score']),
      scheduleId: json['p3_schedule_id'] as String?,
      leaderEmployeeId: json['leader_employee_id'] as String? ?? '',
      templateVersionId: json['p3_template_version_id'] as String?,
      assessedAt: _date(json['assessed_at']),
      submittedAt: _date(json['submitted_at']),
      assessmentObjective: json['assessment_objective'] as String?,
      successCriteria: json['success_criteria'] as String?,
      evidenceExpectation: json['evidence_expectation'] as String?,
      riskContext: json['risk_context'] as String?,
      domains: _list(json['domains'], P3Domain.fromJson),
      scores: _list(json['scores'], P3DomainScore.fromJson),
      items: _list(json['items'], P3Item.fromJson),
      assessedBy: json['assessed_by'] as String?,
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
  final String? scheduleId;
  final String leaderEmployeeId;
  final String? templateVersionId;
  final DateTime? assessedAt;
  final DateTime? submittedAt;
  final String? assessmentObjective;
  final String? successCriteria;
  final String? evidenceExpectation;
  final String? riskContext;
  final List<P3Domain> domains;
  final List<P3DomainScore> scores;
  final List<P3Item> items;
  final String? assessedBy;
  final String? verificationSummary;
  final String? effectivenessResult;
  final String? verifiedBy;
  final DateTime? verifiedAt;

  P3Assessment withItem(P3Item item) {
    return P3Assessment(
      id: id,
      assessmentNo: assessmentNo,
      status: status,
      totalScore: totalScore,
      scheduleId: scheduleId,
      leaderEmployeeId: leaderEmployeeId,
      templateVersionId: templateVersionId,
      assessedAt: assessedAt,
      submittedAt: submittedAt,
      assessmentObjective: assessmentObjective,
      successCriteria: successCriteria,
      evidenceExpectation: evidenceExpectation,
      riskContext: riskContext,
      domains: domains,
      scores: scores,
      items: items
          .map((current) => current.id == item.id ? item : current)
          .toList(growable: false),
      assessedBy: assessedBy,
      verificationSummary: verificationSummary,
      effectivenessResult: effectivenessResult,
      verifiedBy: verifiedBy,
      verifiedAt: verifiedAt,
    );
  }

  P3Assessment withEvidenceCount(String itemId, int count) {
    return P3Assessment(
      id: id,
      assessmentNo: assessmentNo,
      status: status,
      totalScore: totalScore,
      scheduleId: scheduleId,
      leaderEmployeeId: leaderEmployeeId,
      templateVersionId: templateVersionId,
      assessedAt: assessedAt,
      submittedAt: submittedAt,
      assessmentObjective: assessmentObjective,
      successCriteria: successCriteria,
      evidenceExpectation: evidenceExpectation,
      riskContext: riskContext,
      domains: domains,
      scores: scores,
      items: items
          .map(
            (item) =>
                item.id == itemId ? item.copyWith(evidenceCount: count) : item,
          )
          .toList(growable: false),
      assessedBy: assessedBy,
      verificationSummary: verificationSummary,
      effectivenessResult: effectivenessResult,
      verifiedBy: verifiedBy,
      verifiedAt: verifiedAt,
    );
  }

  P3Assessment withStatus(String status) {
    return P3Assessment(
      id: id,
      assessmentNo: assessmentNo,
      status: status,
      totalScore: totalScore,
      scheduleId: scheduleId,
      leaderEmployeeId: leaderEmployeeId,
      templateVersionId: templateVersionId,
      assessedAt: assessedAt,
      submittedAt: submittedAt,
      assessmentObjective: assessmentObjective,
      successCriteria: successCriteria,
      evidenceExpectation: evidenceExpectation,
      riskContext: riskContext,
      domains: domains,
      scores: scores,
      items: items,
      assessedBy: assessedBy,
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
    'p3_schedule_id': scheduleId,
    'leader_employee_id': leaderEmployeeId,
    'p3_template_version_id': templateVersionId,
    'assessed_at': assessedAt?.toIso8601String(),
    'submitted_at': submittedAt?.toIso8601String(),
    'assessment_objective': assessmentObjective,
    'success_criteria': successCriteria,
    'evidence_expectation': evidenceExpectation,
    'risk_context': riskContext,
    'domains': domains.map((domain) => domain.toJson()).toList(),
    'scores': scores.map((score) => score.toJson()).toList(),
    'items': items.map((item) => item.toJson()).toList(),
    'assessed_by': assessedBy,
    'verification_summary': verificationSummary,
    'effectiveness_result': effectivenessResult,
    'verified_by': verifiedBy,
    'verified_at': verifiedAt?.toIso8601String(),
  };
}

class P3Domain {
  const P3Domain({
    required this.id,
    required this.code,
    required this.name,
    required this.sequenceNo,
  });

  factory P3Domain.fromJson(Map<String, dynamic> json) {
    return P3Domain(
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

class P3DomainScore {
  const P3DomainScore({required this.domainId, required this.score});

  factory P3DomainScore.fromJson(Map<String, dynamic> json) {
    return P3DomainScore(
      domainId: json['p3_domain_id'] as String? ?? '',
      score: _double(json['score']),
    );
  }

  final String domainId;
  final double? score;

  Map<String, dynamic> toJson() => {'p3_domain_id': domainId, 'score': score};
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

double? _double(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse('$value');
}
