import 'package:aims_mobile/data/models/module_dashboard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses 5S dashboard metrics with null scores', () {
    final dashboard = FiveSDashboard.fromJson({
      'period_start': '2026-01-01',
      'period_end': '2026-12-31',
      'schedules_by_status': {'scheduled': 2, 'in_progress': 1},
      'completed_assessments': 1,
      'average_total_score': null,
      'average_domain_scores': {
        'SORT': 3.5,
        'SET_IN_ORDER': null,
        'SHINE': 3,
        'STANDARDIZE': 4,
        'SUSTAIN': 2.5,
      },
      'gap_findings': {'total': 2, 'open': 1, 'closed': 1},
      'ranking': [
        {
          'five_s_area_id': 'a1',
          'organization_unit_id': null,
          'rank_no': 1,
          'score': 4.2,
          'calculated_at': '2026-12-17T00:00:00.000Z',
        },
      ],
      'upcoming_schedules': [
        {
          'id': 's1',
          'title': 'Patroli Pagi',
          'five_s_area_id': 'a1',
          'scheduled_start': '2026-12-17T01:00:00.000Z',
          'status': 'scheduled',
          'assessor_user_id': 'u1',
          'is_overdue': true,
        },
      ],
    });

    expect(dashboard.periodStart, '2026-01-01');
    expect(dashboard.schedulesByStatus['scheduled'], 2);
    expect(dashboard.averageTotalScore, isNull);
    expect(dashboard.averageDomainScores['SORT'], 3.5);
    expect(dashboard.averageDomainScores['SET_IN_ORDER'], isNull);
    expect(dashboard.averageDomainScores['SHINE'], 3.0);
    expect(dashboard.gapFindings.open, 1);
    expect(dashboard.ranking.single.score, 4.2);
    expect(dashboard.upcomingSchedules.single.title, 'Patroli Pagi');
    expect(dashboard.upcomingSchedules.single.isOverdue, isTrue);
    expect(dashboard.upcomingSchedules.single.scheduledStart, isNotNull);
  });

  test('parses P3 dashboard metrics with null averages and missing maps', () {
    final dashboard = P3Dashboard.fromJson({
      'period_start': '2026-01-01',
      'period_end': '2026-12-31',
      'schedules_by_status': {'completed': 1},
      'completed_assessments': 1,
      'average_total_score': null,
      'average_domain_scores': {
        'PENGAJARAN': null,
        'PENGAWASAN': 3,
        'PENGONTROLAN': 4,
      },
      'leaders': [],
      'top_leaders': [
        {'leader_employee_id': 'e1', 'average_total_score': 4.5},
      ],
      'leader_monitoring': {
        'required': 2,
        'submitted': 1,
        'not_submitted': 1,
        'leaders': [
          {
            'leader_employee_id': 'e1',
            'submitted': true,
            'average_total_score': 4.5,
          },
          {
            'leader_employee_id': 'e2',
            'submitted': false,
            'average_total_score': null,
          },
        ],
      },
      'hrd_review': {'pending': 1, 'reviewed': 1},
      'gap_findings': {'total': 0, 'open': 0, 'closed': 0},
      'problems': {'registered': 2, 'finding_raised': 1},
      'coaching': {'records': 3, 'open_followups': 1, 'done_followups': 2},
    });

    expect(dashboard.averageTotalScore, isNull);
    expect(dashboard.averageDomainScores['PENGAJARAN'], isNull);
    expect(dashboard.topLeaders.single.averageTotalScore, 4.5);
    expect(dashboard.leaderMonitoring.requiredCount, 2);
    expect(dashboard.leaderMonitoring.notSubmittedCount, 1);
    expect(dashboard.leaderMonitoring.leaders.last.submitted, isFalse);
    expect(dashboard.leaderMonitoring.leaders.last.averageTotalScore, isNull);
    expect(dashboard.hrdReview.pending, 1);
    expect(dashboard.problems.findingRaised, 1);
    expect(dashboard.coaching.doneFollowups, 2);
    expect(dashboard.gapFindings.total, 0);
  });
}
