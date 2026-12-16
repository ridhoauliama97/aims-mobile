import 'package:aims_mobile/data/models/capa_detail.dart';
import 'package:aims_mobile/data/models/capa_summary.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('parses a CAPA summary', () {
    final summary = CapaSummary.fromJson({
      'id': 'c1',
      'action_no': 'CAPA-2026-0001',
      'finding_id': 'f1',
      'title': 'Melengkapi log',
      'status': 'implementation',
      'action_type': 'corrective',
      'planned_start': '2026-12-12',
      'due_date': '2026-12-20',
      'completed_at': null,
      'effectiveness_review_required': false,
    });
    expect(summary.actionNo, 'CAPA-2026-0001');
    expect(summary.status, 'implementation');
    expect(summary.dueDate, DateTime.parse('2026-12-20'));
  });

  test('parses detail with nested records and actions', () {
    final detail = CapaDetail.fromJson({
      'id': 'c1',
      'action_no': 'CAPA-2026-0001',
      'finding_id': 'f1',
      'title': 'Melengkapi log',
      'status': 'root_cause_analysis',
      'due_date': '2026-12-20',
      'finding': {
        'id': 'f1',
        'finding_no': 'FND-1',
        'title': 'Log B3',
        'status': 'assigned',
      },
      'assignment': {'assignee_user_id': 'u1', 'assignee_employee_id': null},
      'root_causes': [
        {
          'id': 'r1',
          'method': '5 Why',
          'cause_description': 'Tidak ada PIC',
          'is_primary': true,
        },
      ],
      'verifications': [
        {
          'id': 'v1',
          'decision': 'rejected',
          'comment': 'Kurang bukti',
          'verifier_user_id': 'u2',
          'verified_at': '2026-12-10T00:00:00Z',
        },
      ],
      'effectiveness_reviews': [],
      'due_date_history': [
        {
          'id': 'd1',
          'previous_due_date': '2026-12-15',
          'new_due_date': '2026-12-20',
          'reason': 'Perpanjangan',
          'changed_at': '2026-12-10T00:00:00Z',
        },
      ],
      'actions': [
        {
          'action_code': 'plan',
          'name': 'Plan',
          'to_state_code': 'action_planned',
        },
      ],
    });
    expect(detail.finding?.findingNo, 'FND-1');
    expect(detail.assignment?.assigneeUserId, 'u1');
    expect(detail.rootCauses.single.isPrimary, isTrue);
    expect(detail.verifications.single.decision, 'rejected');
    expect(detail.dueDateHistory.single.reason, 'Perpanjangan');
    expect(detail.actions.single.actionCode, 'plan');
    expect(detail.isEditable, isTrue);
  });

  test('CapaFieldUpdate applies only provided fields', () {
    final detail = capaDetailFixture();
    final updated = CapaFieldUpdate.description('Baru').applyTo(detail);
    expect(updated.description, 'Baru');
    expect(updated.title, detail.title);
    expect(CapaFieldUpdate.description('Baru').toJson(), {
      'description': 'Baru',
    });
    expect(
      CapaFieldUpdate.effectivenessReviewRequired(true).toJson(),
      {'effectiveness_review_required': true},
    );
    expect(
      CapaFieldUpdate.effectivenessReviewRequired(true)
          .applyTo(detail)
          .effectivenessReviewRequired,
      isTrue,
    );
  });
}
