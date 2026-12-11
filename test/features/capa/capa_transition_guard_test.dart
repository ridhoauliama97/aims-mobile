import 'package:aims_mobile/features/capa/capa_transition_guard.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('plan lists a missing due date and primary root cause', () {
    final detail = capaDetailFixture(
      status: 'root_cause_analysis',
      withDueDate: false,
    );
    final issues = capaPlanIssues(detail);
    expect(
      issues.map((issue) => issue.message),
      containsAll([
        'Jatuh tempo belum ditetapkan.',
        'Penyebab utama belum ditentukan.',
      ]),
    );
  });

  test('plan passes with a due date and a primary root cause', () {
    final detail = capaDetailFixture(
      status: 'root_cause_analysis',
      withRootCause: true,
    );
    expect(capaPlanIssues(detail), isEmpty);
  });
}
