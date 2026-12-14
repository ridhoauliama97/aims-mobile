import 'package:aims_mobile/data/models/capa_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a CAPA row parses its source and audit status', () {
    final row = CapaSummary.fromJson({
      'id': 'c1',
      'action_no': 'CAPA-1',
      'finding_id': 'f1',
      'title': 'Perbaikan',
      'status': 'open',
      'source_module': 'audit',
      'finding_status': 'open',
      'audit_plan_no': 'AP-1',
      'audit_plan_status': 'submitted',
    });

    expect(row.sourceModule, 'audit');
    expect(row.auditPlanStatus, 'submitted');
  });
}
