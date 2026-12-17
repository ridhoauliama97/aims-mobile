class ExecutiveSummary {
  const ExecutiveSummary({
    required this.periodStart,
    required this.periodEnd,
    required this.findings,
    required this.correctiveActions,
    required this.audits,
    required this.fiveS,
    required this.kaizen,
    required this.p3,
    required this.compliance,
    required this.documents,
    required this.trainingAssignments,
    required this.certifications,
    required this.kpiReviewStatus,
    required this.openAlerts,
    required this.risksByStatus,
    required this.overdueTreatments,
    required this.managementReviews,
    required this.overdueActions,
  });

  factory ExecutiveSummary.fromJson(Map<String, dynamic> json) {
    final kpi = _map(json['kpi_results']);
    final risks = _map(json['risks']);
    final reviews = _map(json['management_reviews']);
    return ExecutiveSummary(
      periodStart: json['period_start'] as String? ?? '',
      periodEnd: json['period_end'] as String? ?? '',
      findings: _counts(json['findings']),
      correctiveActions: _counts(json['corrective_actions']),
      audits: _counts(json['audits']),
      fiveS: _counts(json['five_s']),
      kaizen: _counts(json['kaizen']),
      p3: _counts(json['p3']),
      compliance: _counts(json['compliance']),
      documents: _counts(json['documents']),
      trainingAssignments: _counts(json['training_assignments']),
      certifications: _counts(json['certifications']),
      kpiReviewStatus: _counts(kpi['by_review_status']),
      openAlerts: _int(kpi['open_alerts']),
      risksByStatus: _counts(risks['by_status']),
      overdueTreatments: _int(risks['overdue_treatments']),
      managementReviews: _counts(reviews['by_status']),
      overdueActions: _int(reviews['overdue_actions']),
    );
  }

  final String periodStart;
  final String periodEnd;
  final Map<String, int> findings;
  final Map<String, int> correctiveActions;
  final Map<String, int> audits;
  final Map<String, int> fiveS;
  final Map<String, int> kaizen;
  final Map<String, int> p3;
  final Map<String, int> compliance;
  final Map<String, int> documents;
  final Map<String, int> trainingAssignments;
  final Map<String, int> certifications;
  final Map<String, int> kpiReviewStatus;
  final int openAlerts;
  final Map<String, int> risksByStatus;
  final int overdueTreatments;
  final Map<String, int> managementReviews;
  final int overdueActions;

  int _sum(Map<String, int> counts) =>
      counts.values.fold(0, (total, value) => total + value);

  int get totalFindings => _sum(findings);
  int get openFindings => findings.entries
      .where((entry) => entry.key != 'closed' && entry.key != 'cancelled')
      .fold(0, (total, entry) => total + entry.value);
  int get totalCorrectiveActions => _sum(correctiveActions);
  int get openCorrectiveActions => correctiveActions.entries
      .where((entry) => entry.key != 'closed' && entry.key != 'cancelled')
      .fold(0, (total, entry) => total + entry.value);
  int get totalAudits => _sum(audits);
  int get totalP3 => _sum(p3);
  int get totalDocuments => _sum(documents);
  int get totalKpiResults => _sum(kpiReviewStatus);
  int get totalRisks => _sum(risksByStatus);
  int get totalReviews => _sum(managementReviews);
}

Map<String, dynamic> _map(Object? raw) =>
    raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{};

Map<String, int> _counts(Object? raw) {
  final map = _map(raw);
  return {
    for (final entry in map.entries)
      if (entry.value is num || int.tryParse('${entry.value}') != null)
        entry.key: _int(entry.value),
  };
}

int _int(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse('$value') ?? 0;
}
