import 'package:aims_mobile/data/models/capa_dashboard.dart';
import 'package:aims_mobile/data/models/capa_summary.dart';
import 'package:flutter_test/flutter_test.dart';

CapaSummary _capa(
  String id, {
  required String status,
  String? source,
  DateTime? plannedStart,
  DateTime? dueDate,
}) => CapaSummary(
  id: id,
  actionNo: 'CAPA-$id',
  findingId: 'f1',
  title: 'Tindakan $id',
  description: null,
  status: status,
  actionType: 'Corrective',
  plannedStart: plannedStart,
  dueDate: dueDate,
  completedAt: null,
  effectivenessReviewRequired: false,
  sourceModule: source,
);

void main() {
  test('computes CAPA status, aging, sources, overdue and waiting lists', () {
    final data = CapaDashboardData.fromCapas(
      [
        _capa(
          '1',
          status: 'implementation',
          source: 'audit',
          plannedStart: DateTime(2026, 12, 10),
          dueDate: DateTime(2026, 12, 15),
        ),
        _capa(
          '2',
          status: 'submitted_for_verification',
          source: '5s',
          plannedStart: DateTime(2026, 12, 5),
          dueDate: DateTime(2026, 12, 20),
        ),
        _capa(
          '3',
          status: 'open',
          source: null,
          plannedStart: DateTime(2026, 11, 1),
          dueDate: DateTime(2026, 12, 25),
        ),
        _capa('4', status: 'closed', source: 'audit'),
        _capa('5', status: 'cancelled'),
      ],
      now: DateTime(2026, 12, 17),
    );

    expect(data.total, 5);
    expect(data.active, 3);
    expect(data.closed, 1);
    expect(data.overdue, 1);
    expect(data.dueSoon, 1);
    expect(data.waitingVerification, 1);
    expect(data.overdueItems.single.id, '1');
    expect(data.waitingItems.single.id, '2');
    expect(data.statusCounts['implementation'], 1);
    expect(data.statusCounts['closed'], 1);
    expect(data.sourceCounts['audit'], 2);
    expect(data.sourceCounts['lainnya'], 2);
    expect(data.agingBuckets['0-7'], 1);
    expect(data.agingBuckets['8-14'], 1);
    expect(data.agingBuckets['>30'], 1);
  });

  test('handles empty CAPA list', () {
    final data = CapaDashboardData.fromCapas([], now: DateTime(2026, 12, 17));
    expect(data.total, 0);
    expect(data.overdue, 0);
    expect(data.agingBuckets['0-7'], 0);
    expect(data.sourceCounts, isEmpty);
  });
}
