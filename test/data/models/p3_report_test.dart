import 'package:aims_mobile/data/models/p3_assessment.dart';
import 'package:aims_mobile/data/models/p3_item.dart';
import 'package:aims_mobile/data/models/p3_report.dart';
import 'package:aims_mobile/data/models/p3_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

P3Criterion _criterion(String no, String description) => P3Criterion(
  criterionNo: no,
  description: description,
  maxScore: 5,
  weight: 1,
  isRequired: true,
  evidenceRequired: false,
  acceptanceCriteria: null,
  evidenceGuidance: null,
);

P3Item _item(
  String id,
  String no,
  String description, {
  required bool isGap,
}) => P3Item(
  id: id,
  domainId: null,
  criterion: _criterion(no, description),
  score: 3,
  isGap: isGap,
  remarks: null,
  conformityResult: null,
  applicabilityJustification: null,
  objectiveEvidenceSummary: null,
  evidenceCount: 0,
  finding: null,
);

P3Assessment _assessment(String id, List<P3Item> items) => P3Assessment(
  id: id,
  assessmentNo: id,
  status: 'completed',
  totalScore: 3,
  scheduleId: null,
  leaderEmployeeId: 'e1',
  templateVersionId: null,
  assessedAt: null,
  submittedAt: null,
  assessmentObjective: null,
  successCriteria: null,
  evidenceExpectation: null,
  riskContext: null,
  domains: const [],
  scores: const [],
  items: items,
);

void main() {
  test('finds repeat P3 gaps across distinct assessments', () {
    final gaps = findP3RepeatGaps([
      _assessment('a1', [
        _item('i1', '1.1', 'Tidak ada coaching', isGap: true),
        _item('i2', '1.2', 'Catatan hilang', isGap: true),
      ]),
      _assessment('a2', [
        _item('i3', '1.1', 'Tidak ada coaching', isGap: true),
      ]),
    ]);

    expect(gaps.map((gap) => gap.key), ['1.1']);
    expect(gaps.single.assessmentCount, 2);
  });

  test('parses P3 schedule recurrences and generated count', () {
    final detail = P3ScheduleDetail.fromJson({
      'id': 's1',
      'title': 'Jadwal',
      'status': 'scheduled',
      'leader_employee_id': 'e1',
      'recurrences': [
        {
          'id': 'r1',
          'recurrence_rule': 'FREQ=WEEKLY;INTERVAL=1',
          'starts_on': '2026-12-01',
          'ends_on': null,
          'timezone': 'Asia/Jakarta',
        },
      ],
      'generated_count': 3,
      'actions': [],
    });
    expect(detail.recurrences.single.recurrenceRule, 'FREQ=WEEKLY;INTERVAL=1');
    expect(detail.generatedCount, 3);
  });
}
