import 'package:aims_mobile/data/models/five_s_assessment.dart';
import 'package:aims_mobile/data/models/five_s_item.dart';
import 'package:aims_mobile/data/models/five_s_report.dart';
import 'package:flutter_test/flutter_test.dart';

FiveSCriterion _criterion(String no, String description) => FiveSCriterion(
  criterionNo: no,
  description: description,
  maxScore: 5,
  weight: 1,
  isRequired: true,
  evidenceRequired: false,
  acceptanceCriteria: null,
  evidenceGuidance: null,
);

FiveSItem _item(
  String id,
  String no,
  String description, {
  required bool isGap,
}) => FiveSItem(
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

FiveSAssessment _assessment(String id, List<FiveSItem> items) =>
    FiveSAssessment(
      id: id,
      assessmentNo: id,
      status: 'completed',
      totalScore: 3,
      fiveSScheduleId: null,
      completedAt: null,
      patrol: null,
      domains: const [],
      scores: const [],
      items: items,
      assessmentObjective: null,
      successCriteria: null,
      evidenceExpectation: null,
      riskContext: null,
    );

void main() {
  test('finds repeat gap criteria across distinct assessments', () {
    final issues = findFiveSRepeatIssues([
      _assessment('a1', [
        _item('i1', '1.1', 'Area kotor', isGap: true),
        _item('i2', '1.2', 'Label hilang', isGap: true),
        _item('i3', '1.3', 'Tidak gap', isGap: false),
      ]),
      _assessment('a2', [
        _item('i4', '1.1', 'Area kotor', isGap: true),
      ]),
      _assessment('a3', [
        _item('i5', '1.1', 'Area kotor', isGap: true),
        _item('i6', '1.2', 'Label hilang', isGap: true),
      ]),
    ]);

    expect(issues.map((issue) => issue.key), ['1.1', '1.2']);
    expect(issues.first.assessmentCount, 3);
    expect(issues.last.assessmentCount, 2);
    expect(issues.first.description, 'Area kotor');
  });

  test('returns empty when no criterion repeats', () {
    final issues = findFiveSRepeatIssues([
      _assessment('a1', [
        _item('i1', '1.1', 'Area kotor', isGap: true),
      ]),
    ]);
    expect(issues, isEmpty);
  });
}
