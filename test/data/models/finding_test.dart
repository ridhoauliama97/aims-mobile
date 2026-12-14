import 'package:aims_mobile/data/models/finding.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a finding draft carries its audit plan link', () {
    const draft = FindingDraft(
      title: 'Temuan',
      description: 'Deskripsi',
      organizationUnitId: 'u1',
      auditPlanId: 'p1',
    );

    expect(draft.toJson(), {
      'title': 'Temuan',
      'description': 'Deskripsi',
      'organization_unit_id': 'u1',
      'audit_plan_id': 'p1',
    });
  });
}
