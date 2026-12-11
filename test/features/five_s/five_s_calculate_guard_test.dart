import 'package:aims_mobile/features/five_s/five_s_calculate_guard.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('lists every missing required field', () {
    final assessment = fiveSAssessmentFixture(status: 'assessment');
    final issues = calculateIssues(assessment);
    expect(issues.any((issue) => issue.message.contains('Skor')), isTrue);
    expect(
      issues.any((issue) => issue.message.contains('kesesuaian')),
      isTrue,
    );
  });

  test('accepts a complete required item', () {
    final assessment = fiveSAssessmentFixture(
      status: 'assessment',
      complete: true,
    );
    expect(calculateIssues(assessment), isEmpty);
  });

  test('requires a justification for not applicable', () {
    final assessment = fiveSAssessmentFixture(status: 'assessment').withItem(
      fiveSItemFixture(
        conformity: 'not_applicable',
        evidenceRequired: true,
      ),
    );
    final issues = calculateIssues(assessment);
    expect(
      issues.any((issue) => issue.message.contains('Alasan')),
      isTrue,
    );
  });

  test('requires remarks for partial or nonconforming', () {
    final assessment = fiveSAssessmentFixture(status: 'assessment').withItem(
      fiveSItemFixture(score: 2, conformity: 'partially_conforming'),
    );
    final issues = calculateIssues(assessment);
    expect(
      issues.any((issue) => issue.message.contains('Catatan')),
      isTrue,
    );
  });

  test('requires evidence and summary when the criterion demands it', () {
    final assessment = fiveSAssessmentFixture(status: 'assessment').withItem(
      fiveSItemFixture(
        score: 2,
        conformity: 'conforming',
        evidenceRequired: true,
      ),
    );
    final issues = calculateIssues(assessment);
    expect(
      issues.any((issue) => issue.message.contains('Bukti')),
      isTrue,
    );
  });
}
