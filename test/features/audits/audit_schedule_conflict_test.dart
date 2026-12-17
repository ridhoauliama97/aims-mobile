import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/features/audits/audit_schedule_conflict.dart';
import 'package:flutter_test/flutter_test.dart';

AuditPlanSummary _plan(
  String id, {
  required String status,
  String? lead,
  String? unit,
  DateTime? start,
  DateTime? end,
}) => AuditPlanSummary(
  id: id,
  planNo: 'AP-$id',
  title: 'Audit $id',
  status: status,
  plannedStart: start,
  plannedEnd: end,
  organizationUnitId: unit,
  leadAuditorUserId: lead,
);

void main() {
  test('finds overlap for same lead auditor on active plans only', () {
    final plans = [
      _plan(
        'current',
        status: 'planned',
        lead: 'u1',
        start: DateTime(2026, 12, 10),
        end: DateTime(2026, 12, 12),
      ),
      _plan(
        'overlap',
        status: 'scheduled',
        lead: 'u1',
        start: DateTime(2026, 12, 12),
        end: DateTime(2026, 12, 14),
      ),
      _plan(
        'other-lead',
        status: 'scheduled',
        lead: 'u2',
        start: DateTime(2026, 12, 11),
        end: DateTime(2026, 12, 13),
      ),
      _plan(
        'closed',
        status: 'closed',
        lead: 'u1',
        start: DateTime(2026, 12, 11),
        end: DateTime(2026, 12, 13),
      ),
      _plan(
        'later',
        status: 'planned',
        lead: 'u1',
        start: DateTime(2026, 12, 20),
        end: DateTime(2026, 12, 21),
      ),
    ];

    final conflicts = findAuditScheduleConflicts(
      plans: plans,
      currentPlanId: 'current',
      leadAuditorUserId: 'u1',
      start: DateTime(2026, 12, 12, 8),
      end: DateTime(2026, 12, 12, 12),
    );

    expect(conflicts.map((c) => c.planId), ['overlap']);
    expect(conflicts.single.reason, 'Auditor utama sama');
  });

  test('finds unit auditee conflict even with a different auditor', () {
    final conflicts = findAuditScheduleConflicts(
      plans: [
        _plan(
          'unit-conflict',
          status: 'in_progress',
          lead: 'u2',
          unit: 'unit-a',
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 20),
        ),
      ],
      currentPlanId: 'current',
      leadAuditorUserId: 'u1',
      organizationUnitId: 'unit-a',
      start: DateTime(2026, 12, 10),
      end: DateTime(2026, 12, 11),
    );
    expect(conflicts.single.planId, 'unit-conflict');
    expect(conflicts.single.reason, 'Unit auditee sama');
  });

  test('returns empty when lead auditor is missing or no overlap', () {
    final plans = [
      _plan(
        'p1',
        status: 'scheduled',
        lead: 'u1',
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 2),
      ),
    ];

    expect(
      findAuditScheduleConflicts(
        plans: plans,
        currentPlanId: 'current',
        leadAuditorUserId: null,
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 2),
      ),
      isEmpty,
    );
    expect(
      findAuditScheduleConflicts(
        plans: plans,
        currentPlanId: 'current',
        leadAuditorUserId: 'u1',
        start: DateTime(2026, 12, 5),
        end: DateTime(2026, 12, 6),
      ),
      isEmpty,
    );
  });
}
