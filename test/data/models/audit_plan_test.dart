import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const summaryJson = {
    'id': 'p1',
    'plan_no': 'AP-2026-0001',
    'title': 'Audit QA',
    'status': 'scheduled',
    'planned_start': '2026-12-01T00:00:00.000Z',
    'planned_end': '2026-12-02T00:00:00.000Z',
    'organization_unit_id': 'u1',
    'lead_auditor_user_id': 'user-1',
  };

  test('parses a plan summary with dates and status', () {
    final summary = AuditPlanSummary.fromJson(summaryJson);

    expect(summary.planNo, 'AP-2026-0001');
    expect(summary.plannedStart?.year, 2026);
    expect(summary.leadAuditorUserId, 'user-1');
    expect(summary.toJson()['plan_no'], 'AP-2026-0001');
  });

  test('parses execution, actions, auditors and findings', () {
    final detail = AuditPlanDetail.fromJson({
      ...summaryJson,
      'objective': 'Memastikan proses sesuai standar.',
      'programme': {'name': 'Program Audit 2026'},
      'risk_basis': 'Risiko proses tinggi.',
      'process_importance': 'Proses inti.',
      'previous_results_summary': 'Temuan minor sebelumnya.',
      'scope_basis': 'Seluruh lini produksi.',
      'changes_affecting_qms': 'Prosedur shift berubah.',
      'audit_criteria': 'ISO 9001:2015 klausul 8.1.',
      'execution': {
        'id': 'e1',
        'execution_no': 'AE-1',
        'status': 'in_progress',
      },
      'actions': [
        {
          'action_code': 'submit',
          'name': 'Submit',
          'to_state_code': 'submitted',
          'requires_comment': false,
          'requires_evidence': false,
        },
      ],
      'auditors': [
        {'user_id': 'user-1', 'is_lead': true},
      ],
      'schedules': [
        {
          'scheduled_start': '2026-12-01T01:00:00.000Z',
          'scheduled_end': '2026-12-01T09:00:00.000Z',
          'status': 'scheduled',
        },
      ],
      'scopes': [
        {'organization_unit_id': 'u1', 'description': 'Audit dokumentasi.'},
      ],
      'findings': [
        {
          'id': 'f1',
          'finding_no': 'F-1',
          'status': 'assigned',
          'title': 'Temuan',
          'due_date': '2026-12-31',
          'corrective_actions': [
            {
              'id': 'c1',
              'action_no': 'CAPA-1',
              'title': 'Perbaikan',
              'status': 'open',
              'due_date': '2026-12-31',
            },
          ],
        },
      ],
    });

    expect(detail.execution?.id, 'e1');
    expect(detail.programmeName, 'Program Audit 2026');
    expect(detail.riskBasis, 'Risiko proses tinggi.');
    expect(detail.processImportance, 'Proses inti.');
    expect(detail.previousResultsSummary, 'Temuan minor sebelumnya.');
    expect(detail.scopeBasis, 'Seluruh lini produksi.');
    expect(detail.changesAffectingQms, 'Prosedur shift berubah.');
    expect(detail.auditCriteria, 'ISO 9001:2015 klausul 8.1.');
    expect(detail.scopes.single.description, 'Audit dokumentasi.');
    expect(detail.actions.single.actionCode, 'submit');
    expect(detail.auditors.single.isLead, isTrue);
    expect(detail.findings.single.findingNo, 'F-1');
    expect(detail.findings.single.dueDate?.year, 2026);
    expect(detail.findings.single.correctiveActions.single.status, 'open');
    expect(detail.toJson()['execution']['id'], 'e1');
    expect(detail.toJson()['audit_criteria'], 'ISO 9001:2015 klausul 8.1.');
  });

  test('keeps unknown optional fields null', () {
    final detail = AuditPlanDetail.fromJson({
      'id': 'p2',
      'plan_no': 'AP-2026-0002',
      'title': 'Audit tanpa data',
      'status': 'draft',
    });

    expect(detail.objective, isNull);
    expect(detail.execution, isNull);
    expect(detail.actions, isEmpty);
    expect(detail.summary.plannedStart, isNull);
    expect(detail.summary.status, 'draft');
  });
}
