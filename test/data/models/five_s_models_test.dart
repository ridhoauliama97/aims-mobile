import 'package:aims_mobile/core/widgets/status_badge.dart';
import 'package:aims_mobile/data/models/five_s_assessment.dart';
import 'package:aims_mobile/data/models/five_s_item.dart';
import 'package:aims_mobile/data/models/five_s_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('parses a schedule summary with area and assessor', () {
    final schedule = FiveSScheduleSummary.fromJson({
      'id': 's1',
      'title': 'Patroli 5S Line 1',
      'status': 'scheduled',
      'scheduled_start': '2026-12-12T01:00:00.000Z',
      'five_s_area_id': 'a1',
      'organization_unit_id': 'u1',
      'assessor_user_id': 'user-1',
    });
    expect(schedule.title, 'Patroli 5S Line 1');
    expect(schedule.scheduledStart, DateTime.parse('2026-12-12T01:00:00.000Z'));
    expect(schedule.fiveSAreaId, 'a1');
  });

  test('parses assessment items with decimal strings and finding', () {
    final assessment = FiveSAssessment.fromJson({
      'id': 'ae1',
      'assessment_no': 'AE-1',
      'status': 'assessment',
      'total_score': '82.5',
      'five_s_schedule_id': 's1',
      'assessed_at': '2026-12-12T02:00:00.000Z',
      'verification_summary': 'Sudah diverifikasi koordinator.',
      'effectiveness_result': 'effective',
      'verified_by': 'user-2',
      'verified_at': '2026-12-12T03:00:00.000Z',
      'domains': [
        {'id': 'd1', 'code': 'SORT', 'name': 'Sort', 'sequence_no': 1},
      ],
      'scores': [
        {'five_s_domain_id': 'd1', 'score': '80'},
      ],
      'items': [
        {
          'id': 'i1',
          'domain_id': 'd1',
          'criterion': {
            'criterion_no': '1',
            'description': 'Barang tidak perlu',
            'max_score': '4',
            'weight': '4',
            'is_required': true,
            'evidence_required': true,
            'acceptance_criteria': 'Tidak ada barang',
            'evidence_guidance': 'Foto area',
          },
          'score': '3',
          'is_gap': false,
          'remarks': 'Ada 2 barang',
          'conformity_result': 'partially_conforming',
          'applicability_justification': null,
          'objective_evidence_summary': '2 barang di sudut',
          'evidence_count': 1,
          'finding': {'id': 'f1', 'finding_no': 'FND-1', 'status': 'open'},
        },
      ],
    });
    expect(assessment.totalScore, 82.5);
    expect(assessment.assessedAt?.hour, 2);
    expect(assessment.verificationSummary, 'Sudah diverifikasi koordinator.');
    expect(assessment.effectivenessResult, 'effective');
    expect(assessment.verifiedBy, 'user-2');
    expect(assessment.verifiedAt?.hour, 3);
    expect(assessment.items.single.criterion.maxScore, 4);
    expect(assessment.items.single.score, 3);
    expect(assessment.items.single.finding?.findingNo, 'FND-1');
    final updated = assessment.withItem(
      assessment.items.single.copyWith(remarks: 'Baru'),
    );
    expect(updated.verificationSummary, 'Sudah diverifikasi koordinator.');
    expect(assessment.toJson()['effectiveness_result'], 'effective');
  });

  test('fiveSItemUpdate merges and applies only provided fields', () {
    final first = FiveSItemUpdate.remarks('A');
    final merged = first.merge(FiveSItemUpdate.score(2));
    final item = fiveSItemFixture();
    final updated = merged.applyTo(item);
    expect(updated.remarks, 'A');
    expect(updated.score, 2);
    expect(updated.conformityResult, item.conformityResult);
  });

  test('maps 5S statuses to Indonesian labels', () {
    expect(statusLabel('assessment'), 'Penilaian');
    expect(statusLabel('score_calculation'), 'Hitung Skor');
    expect(statusLabel('gap_evaluated'), 'Evaluasi Gap');
  });
}
