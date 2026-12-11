import 'package:aims_mobile/features/p3/p3_submit_guard.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('lists missing scores, conformity, and evidence', () {
    final assessment = p3AssessmentFixture(itemCount: 1).withItem(
      p3ItemFixture(evidenceRequired: true),
    );
    final issues = p3SubmitIssues(assessment);
    expect(
      issues.map((issue) => issue.message),
      containsAll(['Skor belum diisi.', 'Hasil kesesuaian belum dipilih.']),
    );
  });

  test('a complete item has no issues', () {
    final assessment = p3AssessmentFixture(itemCount: 1).withItem(
      p3ItemFixture(score: 4, conformity: 'conforming', remarks: 'OK'),
    );
    expect(p3SubmitIssues(assessment), isEmpty);
  });

  test('not applicable needs a justification and skips score/evidence', () {
    final missing = p3AssessmentFixture(itemCount: 1).withItem(
      p3ItemFixture(conformity: 'not_applicable'),
    );
    expect(
      p3SubmitIssues(missing).single.message,
      'Alasan tidak berlaku belum diisi.',
    );

    final complete = p3AssessmentFixture(itemCount: 1).withItem(
      p3ItemFixture(
        conformity: 'not_applicable',
        applicability: 'Tidak relevan',
      ),
    );
    expect(p3SubmitIssues(complete), isEmpty);
  });

  test('partial/nonconforming needs remarks; evidence needs photo and summary', () {
    final partial = p3AssessmentFixture(itemCount: 1).withItem(
      p3ItemFixture(score: 3, conformity: 'partially_conforming'),
    );
    expect(
      p3SubmitIssues(partial).single.message,
      'Catatan untuk hasil sebagian/tidak sesuai belum diisi.',
    );

    final evidence = p3AssessmentFixture(itemCount: 1).withItem(
      p3ItemFixture(
        score: 4,
        conformity: 'conforming',
        evidenceRequired: true,
      ),
    );
    expect(
      p3SubmitIssues(evidence).single.message,
      'Bukti foto/ringkasan bukti belum lengkap.',
    );
  });
}
