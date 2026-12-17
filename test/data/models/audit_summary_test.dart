import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/data/models/audit_summary.dart';
import 'package:flutter_test/flutter_test.dart';

AuditPlanSummary _plan(
  String id, {
  required String status,
  DateTime? start,
  DateTime? end,
  String? lead,
  String? unit,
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
  test('computes status counts, completion, overdue, load, and coverage', () {
    final summary = AuditSummary.fromPlans(
      [
        _plan(
          '1',
          status: 'in_progress',
          start: DateTime(2026, 12, 10),
          end: DateTime(2026, 12, 15),
          lead: 'u1',
          unit: 'unit-a',
        ),
        _plan(
          '2',
          status: 'scheduled',
          start: DateTime(2026, 12, 25),
          end: DateTime(2026, 12, 28),
          lead: 'u1',
          unit: 'unit-b',
        ),
        _plan(
          '3',
          status: 'completed',
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 5),
          lead: 'u2',
          unit: 'unit-a',
        ),
        _plan(
          '4',
          status: 'closed',
          start: DateTime(2026, 11, 1),
          end: DateTime(2026, 11, 5),
        ),
      ],
      now: DateTime(2026, 12, 17),
    );

    expect(summary.totalPlans, 4);
    expect(summary.statusCounts['in_progress'], 1);
    expect(summary.activeCount, 2);
    expect(summary.completedCount, 2);
    expect(summary.completionRate, 0.5);
    expect(summary.overduePlans.single.id, '1');
    expect(summary.upcomingPlans.single.id, '2');
    expect(summary.auditorLoad, {'u1': 2});
    expect(summary.unitCoverage, {'unit-a': 1, 'unit-b': 1});
  });

  test('handles an empty plan list', () {
    final summary = AuditSummary.fromPlans([], now: DateTime(2026, 12, 17));
    expect(summary.totalPlans, 0);
    expect(summary.completionRate, isNull);
    expect(summary.overduePlans, isEmpty);
    expect(summary.auditorLoad, isEmpty);
  });
}
