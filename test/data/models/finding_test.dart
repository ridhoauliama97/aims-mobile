import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/data/models/finding_detail.dart';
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

  test('a finding parses type and classification ids', () {
    final finding = Finding.fromJson({
      'id': 'f1',
      'finding_no': 'FND-1',
      'status': 'open',
      'title': 'Temuan',
      'finding_type_id': 'type-1',
      'finding_classification_id': 'class-1',
    });

    expect(finding.findingTypeId, 'type-1');
    expect(finding.findingClassificationId, 'class-1');
    expect(finding.toJson()['finding_type_id'], 'type-1');
  });

  test(
    'a finding detail parses assignment, sources, and corrective actions',
    () {
      final detail = FindingDetail.fromJson({
        'id': 'f1',
        'finding_no': 'FND-1',
        'status': 'assigned',
        'title': 'Temuan',
        'details': {'description': 'Log belum lengkap.'},
        'assignment': {
          'assignee_user_id': 'user-1',
          'assignee_employee_id': 'emp-1',
          'assignee_organization_unit_id': 'unit-1',
        },
        'sources': [
          {'source_type': 'audit_plan', 'source_id': 'plan-1'},
        ],
        'corrective_actions': [
          {
            'id': 'c1',
            'action_no': 'CAPA-1',
            'title': 'Perbaikan',
            'status': 'open',
            'due_date': '2026-12-31',
          },
        ],
      });

      expect(detail.assignment?.assigneeUserId, 'user-1');
      expect(detail.assignment?.assigneeEmployeeId, 'emp-1');
      expect(detail.assignment?.assigneeOrganizationUnitId, 'unit-1');
      expect(detail.sources.single.sourceType, 'audit_plan');
      expect(detail.sources.single.sourceId, 'plan-1');
      expect(detail.correctiveActions.single.actionNo, 'CAPA-1');
      expect(detail.correctiveActions.single.dueDate?.year, 2026);
    },
  );
}
