import 'package:aims_mobile/data/models/p3_assessment.dart';
import 'package:aims_mobile/data/models/p3_item.dart';
import 'package:aims_mobile/data/models/p3_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('parses a schedule summary with leader and assessor', () {
    final summary = P3ScheduleSummary.fromJson({
      'id': 's1',
      'title': 'P3 Kepala Shift',
      'status': 'scheduled',
      'leader_employee_id': 'emp-leader',
      'assessor_user_id': 'user-1',
      'scheduled_start': '2026-12-12T01:00:00.000Z',
      'organization_unit_id': 'u1',
      'p3_template_version_id': 'v1',
    });
    expect(summary.title, 'P3 Kepala Shift');
    expect(summary.leaderEmployeeId, 'emp-leader');
    expect(summary.scheduledStart, DateTime.parse('2026-12-12T01:00:00.000Z'));
  });

  test('parses details with assessment, actions, and context', () {
    final detail = P3ScheduleDetail.fromJson({
      'id': 's1',
      'title': 'P3 Kepala Shift',
      'status': 'scheduled',
      'leader_employee_id': 'emp-leader',
      'assessor_user_id': 'user-1',
      'assessment_objective': 'Menilai pengajaran',
      'success_criteria': 'Standar diterapkan',
      'evidence_expectation': 'Foto sesi',
      'risk_context': 'Lini produksi',
      'assessment': {
        'id': 'a1',
        'assessment_no': 'P3A-1',
        'status': 'in_progress',
      },
      'actions': [
        {
          'action_code': 'start',
          'name': 'Mulai',
          'to_state_code': 'in_progress',
        },
      ],
    });
    expect(detail.id, 's1');
    expect(detail.assessment?.id, 'a1');
    expect(detail.canStart, isTrue);
  });

  test('parses assessment items with decimals, evidence, and finding', () {
    final assessment = P3Assessment.fromJson({
      'id': 'a1',
      'assessment_no': 'P3A-1',
      'status': 'submitted',
      'total_score': '82.5',
      'p3_schedule_id': 's1',
      'leader_employee_id': 'emp-leader',
      'domains': [
        {
          'id': 'd1',
          'code': 'PENGAJARAN',
          'name': 'Pengajaran',
          'sequence_no': 1,
        },
      ],
      'scores': [
        {'p3_domain_id': 'd1', 'score': '90'},
      ],
      'items': [
        {
          'id': 'i1',
          'domain_id': 'd1',
          'criterion': {
            'criterion_no': '1',
            'description': 'Kriteria 1',
            'max_score': '5',
            'weight': null,
            'is_required': true,
            'evidence_required': true,
            'acceptance_criteria': 'Ada bukti',
            'evidence_guidance': 'Foto',
          },
          'score': '4',
          'is_gap': false,
          'remarks': 'Baik',
          'conformity_result': 'conforming',
          'applicability_justification': null,
          'objective_evidence_summary': 'Foto sesi',
          'evidence_count': 1,
          'finding': {'id': 'f1', 'finding_no': 'FND-1', 'status': 'open'},
        },
      ],
    });
    expect(assessment.totalScore, 82.5);
    expect(assessment.scores.single.score, 90);
    expect(assessment.items.single.criterion.maxScore, 5);
    expect(assessment.items.single.evidenceCount, 1);
    expect(assessment.items.single.finding?.findingNo, 'FND-1');
  });

  test('parses verification and effectiveness fields', () {
    final assessment = P3Assessment.fromJson({
      'id': 'a1',
      'assessment_no': 'P3A-1',
      'status': 'completed',
      'leader_employee_id': 'emp-leader',
      'assessed_by': 'user-1',
      'verification_summary': 'Verifikasi selesai.',
      'effectiveness_result': 'partially_effective',
      'verified_by': 'user-2',
      'verified_at': '2026-12-13T04:00:00.000Z',
    });

    expect(assessment.assessedBy, 'user-1');
    expect(assessment.verificationSummary, 'Verifikasi selesai.');
    expect(assessment.effectivenessResult, 'partially_effective');
    expect(assessment.verifiedBy, 'user-2');
    expect(assessment.verifiedAt?.hour, 4);
    final updated = assessment.withStatus('completed');
    expect(updated.verificationSummary, 'Verifikasi selesai.');
    expect(assessment.toJson()['effectiveness_result'], 'partially_effective');
  });

  test('mergePatch keeps criterion/domain/evidence and takes scalars', () {
    final cached = p3ItemFixture(evidenceCount: 3);
    final patch = P3Item.fromJson({
      'id': 'i1',
      'score': '4',
      'is_gap': true,
      'remarks': 'Baru',
      'conformity_result': 'nonconforming',
      'applicability_justification': null,
      'objective_evidence_summary': 'Bukti',
    });
    final merged = cached.mergePatch(patch);
    expect(merged.score, 4);
    expect(merged.remarks, 'Baru');
    expect(merged.domainId, 'd1');
    expect(merged.criterion.maxScore, 5);
    expect(merged.evidenceCount, 3);
  });

  test('p3ItemUpdate merges and applies only provided fields', () {
    final merged = P3ItemUpdate.remarks('A').merge(P3ItemUpdate.score(2));
    final updated = merged.applyTo(p3ItemFixture());
    expect(updated.remarks, 'A');
    expect(updated.score, 2);
    expect(updated.conformityResult, isNull);
  });
}
