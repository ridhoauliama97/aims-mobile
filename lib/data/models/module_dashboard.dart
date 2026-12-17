class GapFindingsSummary {
  const GapFindingsSummary({
    required this.total,
    required this.open,
    required this.closed,
  });

  factory GapFindingsSummary.fromJson(Object? raw) {
    final json = raw is Map ? Map<String, dynamic>.from(raw) : const {};
    return GapFindingsSummary(
      total: _int(json['total']),
      open: _int(json['open']),
      closed: _int(json['closed']),
    );
  }

  final int total;
  final int open;
  final int closed;
}

class FiveSDashboardRanking {
  const FiveSDashboardRanking({
    required this.fiveSAreaId,
    required this.organizationUnitId,
    required this.rankNo,
    required this.score,
    required this.calculatedAt,
  });

  factory FiveSDashboardRanking.fromJson(Map<String, dynamic> json) {
    return FiveSDashboardRanking(
      fiveSAreaId: json['five_s_area_id'] as String? ?? '',
      organizationUnitId: json['organization_unit_id'] as String?,
      rankNo: _int(json['rank_no']),
      score: _double(json['score']),
      calculatedAt: json['calculated_at'] as String?,
    );
  }

  final String fiveSAreaId;
  final String? organizationUnitId;
  final int rankNo;
  final double? score;
  final String? calculatedAt;
}

class FiveSDashboardSchedule {
  const FiveSDashboardSchedule({
    required this.id,
    required this.title,
    required this.fiveSAreaId,
    required this.scheduledStart,
    required this.status,
    required this.isOverdue,
  });

  factory FiveSDashboardSchedule.fromJson(Map<String, dynamic> json) {
    return FiveSDashboardSchedule(
      id: json['id'] as String? ?? '',
      title: json['title'] as String?,
      fiveSAreaId: json['five_s_area_id'] as String? ?? '',
      scheduledStart: DateTime.tryParse('${json['scheduled_start'] ?? ''}'),
      status: json['status'] as String? ?? '',
      isOverdue: json['is_overdue'] as bool? ?? false,
    );
  }

  final String id;
  final String? title;
  final String fiveSAreaId;
  final DateTime? scheduledStart;
  final String status;
  final bool isOverdue;
}

class FiveSDashboard {
  const FiveSDashboard({
    required this.periodStart,
    required this.periodEnd,
    required this.schedulesByStatus,
    required this.completedAssessments,
    required this.averageTotalScore,
    required this.averageDomainScores,
    required this.gapFindings,
    required this.ranking,
    required this.upcomingSchedules,
  });

  factory FiveSDashboard.fromJson(Map<String, dynamic> json) {
    return FiveSDashboard(
      periodStart: json['period_start'] as String? ?? '',
      periodEnd: json['period_end'] as String? ?? '',
      schedulesByStatus: _statusCounts(json['schedules_by_status']),
      completedAssessments: _int(json['completed_assessments']),
      averageTotalScore: _double(json['average_total_score']),
      averageDomainScores: _nullableDoubles(json['average_domain_scores']),
      gapFindings: GapFindingsSummary.fromJson(json['gap_findings']),
      ranking: _list(json['ranking'])
          .map(FiveSDashboardRanking.fromJson)
          .toList(growable: false),
      upcomingSchedules: _list(json['upcoming_schedules'])
          .map(FiveSDashboardSchedule.fromJson)
          .toList(growable: false),
    );
  }

  final String periodStart;
  final String periodEnd;
  final Map<String, int> schedulesByStatus;
  final int completedAssessments;
  final double? averageTotalScore;
  final Map<String, double?> averageDomainScores;
  final GapFindingsSummary gapFindings;
  final List<FiveSDashboardRanking> ranking;
  final List<FiveSDashboardSchedule> upcomingSchedules;
}

class P3LeaderScore {
  const P3LeaderScore({
    required this.leaderEmployeeId,
    required this.assessments,
    required this.averageTotalScore,
  });

  factory P3LeaderScore.fromJson(Map<String, dynamic> json) {
    return P3LeaderScore(
      leaderEmployeeId: json['leader_employee_id'] as String? ?? '',
      assessments: json['assessments'] == null ? null : _int(json['assessments']),
      averageTotalScore: _double(json['average_total_score']),
    );
  }

  final String leaderEmployeeId;
  final int? assessments;
  final double? averageTotalScore;
}

class P3MonitoredLeader {
  const P3MonitoredLeader({
    required this.leaderEmployeeId,
    required this.submitted,
    required this.averageTotalScore,
  });

  factory P3MonitoredLeader.fromJson(Map<String, dynamic> json) {
    return P3MonitoredLeader(
      leaderEmployeeId: json['leader_employee_id'] as String? ?? '',
      submitted: json['submitted'] as bool? ?? false,
      averageTotalScore: _double(json['average_total_score']),
    );
  }

  final String leaderEmployeeId;
  final bool submitted;
  final double? averageTotalScore;
}

class P3LeaderMonitoring {
  const P3LeaderMonitoring({
    required this.requiredCount,
    required this.submittedCount,
    required this.notSubmittedCount,
    required this.leaders,
  });

  factory P3LeaderMonitoring.fromJson(Object? raw) {
    final json = raw is Map ? Map<String, dynamic>.from(raw) : const {};
    return P3LeaderMonitoring(
      requiredCount: _int(json['required']),
      submittedCount: _int(json['submitted']),
      notSubmittedCount: _int(json['not_submitted']),
      leaders: _list(
        json['leaders'],
      ).map(P3MonitoredLeader.fromJson).toList(growable: false),
    );
  }

  final int requiredCount;
  final int submittedCount;
  final int notSubmittedCount;
  final List<P3MonitoredLeader> leaders;
}

class P3HrdReview {
  const P3HrdReview({required this.pending, required this.reviewed});

  factory P3HrdReview.fromJson(Object? raw) {
    final json = raw is Map ? Map<String, dynamic>.from(raw) : const {};
    return P3HrdReview(
      pending: _int(json['pending']),
      reviewed: _int(json['reviewed']),
    );
  }

  final int pending;
  final int reviewed;
}

class P3ProblemSummary {
  const P3ProblemSummary({
    required this.registered,
    required this.findingRaised,
  });

  factory P3ProblemSummary.fromJson(Object? raw) {
    final json = raw is Map ? Map<String, dynamic>.from(raw) : const {};
    return P3ProblemSummary(
      registered: _int(json['registered']),
      findingRaised: _int(json['finding_raised']),
    );
  }

  final int registered;
  final int findingRaised;
}

class P3CoachingSummary {
  const P3CoachingSummary({
    required this.records,
    required this.openFollowups,
    required this.doneFollowups,
  });

  factory P3CoachingSummary.fromJson(Object? raw) {
    final json = raw is Map ? Map<String, dynamic>.from(raw) : const {};
    return P3CoachingSummary(
      records: _int(json['records']),
      openFollowups: _int(json['open_followups']),
      doneFollowups: _int(json['done_followups']),
    );
  }

  final int records;
  final int openFollowups;
  final int doneFollowups;
}

class P3Dashboard {
  const P3Dashboard({
    required this.periodStart,
    required this.periodEnd,
    required this.schedulesByStatus,
    required this.completedAssessments,
    required this.averageTotalScore,
    required this.averageDomainScores,
    required this.leaders,
    required this.topLeaders,
    required this.leaderMonitoring,
    required this.hrdReview,
    required this.gapFindings,
    required this.problems,
    required this.coaching,
  });

  factory P3Dashboard.fromJson(Map<String, dynamic> json) {
    return P3Dashboard(
      periodStart: json['period_start'] as String? ?? '',
      periodEnd: json['period_end'] as String? ?? '',
      schedulesByStatus: _statusCounts(json['schedules_by_status']),
      completedAssessments: _int(json['completed_assessments']),
      averageTotalScore: _double(json['average_total_score']),
      averageDomainScores: _nullableDoubles(json['average_domain_scores']),
      leaders: _list(json['leaders'])
          .map(P3LeaderScore.fromJson)
          .toList(growable: false),
      topLeaders: _list(json['top_leaders'])
          .map(P3LeaderScore.fromJson)
          .toList(growable: false),
      leaderMonitoring: P3LeaderMonitoring.fromJson(json['leader_monitoring']),
      hrdReview: P3HrdReview.fromJson(json['hrd_review']),
      gapFindings: GapFindingsSummary.fromJson(json['gap_findings']),
      problems: P3ProblemSummary.fromJson(json['problems']),
      coaching: P3CoachingSummary.fromJson(json['coaching']),
    );
  }

  final String periodStart;
  final String periodEnd;
  final Map<String, int> schedulesByStatus;
  final int completedAssessments;
  final double? averageTotalScore;
  final Map<String, double?> averageDomainScores;
  final List<P3LeaderScore> leaders;
  final List<P3LeaderScore> topLeaders;
  final P3LeaderMonitoring leaderMonitoring;
  final P3HrdReview hrdReview;
  final GapFindingsSummary gapFindings;
  final P3ProblemSummary problems;
  final P3CoachingSummary coaching;
}

Map<String, int> _statusCounts(Object? raw) {
  if (raw is! Map) {
    return const {};
  }
  return {
    for (final entry in raw.entries) '${entry.key}': _int(entry.value),
  };
}

Map<String, double?> _nullableDoubles(Object? raw) {
  if (raw is! Map) {
    return const {};
  }
  return {
    for (final entry in raw.entries) '${entry.key}': _double(entry.value),
  };
}

List<Map<String, dynamic>> _list(Object? raw) {
  if (raw is! List) {
    return const [];
  }
  return raw
      .whereType<Map>()
      .map((row) => Map<String, dynamic>.from(row))
      .toList(growable: false);
}

int _int(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse('$value') ?? 0;
}

double? _double(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse('$value');
}
