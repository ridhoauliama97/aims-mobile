import 'package:aims_mobile/data/models/executive_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses executive summary counts and nested sections', () {
    final summary = ExecutiveSummary.fromJson({
      'period_start': '2026-01-01',
      'period_end': '2026-12-31',
      'findings': {'open': 1, 'closed': 2, 'assigned': 2},
      'corrective_actions': {'open': 1, 'closed': 3, 'cancelled': 2},
      'audits': {'scheduled': 4, 'completed': 2},
      'five_s': {'gap_evaluated': 1},
      'kaizen': {},
      'p3': {'completed': 1, 'in_progress': 1},
      'compliance': {},
      'documents': {'published': 1},
      'training_assignments': {},
      'certifications': {},
      'kpi_results': {
        'by_review_status': {'approved': 35},
        'open_alerts': 2,
      },
      'risks': {
        'by_status': {'open': 1},
        'overdue_treatments': 3,
      },
      'management_reviews': {
        'by_status': {'completed': 1},
        'overdue_actions': 1,
      },
    });

    expect(summary.totalFindings, 5);
    expect(summary.openFindings, 3);
    expect(summary.totalCorrectiveActions, 6);
    expect(summary.openCorrectiveActions, 1);
    expect(summary.totalAudits, 6);
    expect(summary.totalP3, 2);
    expect(summary.totalDocuments, 1);
    expect(summary.totalKpiResults, 35);
    expect(summary.openAlerts, 2);
    expect(summary.overdueTreatments, 3);
    expect(summary.overdueActions, 1);
    expect(summary.totalRisks, 1);
  });
}
