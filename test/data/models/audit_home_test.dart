import 'package:aims_mobile/data/models/audit_home.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses summary, buckets and sorts overdue first', () {
    final work = AuditHome.fromJson({
      'summary': {
        'todo': 1, 'waiting': 1, 'overdue': 1,
        'sla_risk': 1, 'exceptions': 1, 'total': 2,
      },
      'progress': {'target': 4, 'actual': 2, 'percent': 50},
      'items': [
        {
          'id': 'a1', 'code': 'AP-1', 'title': 'Audit Produksi', 'status': 'scheduled',
          'due_date': '2026-12-20', 'overdue': false, 'sla_risk': true,
          'exception': false, 'next_action': 'Submit',
          'bucket': 'todo', 'href': '/audit/plans/a1',
        },
        {
          'id': 'a2', 'code': 'AP-2', 'title': 'Audit QC', 'status': 'submitted',
          'due_date': '2026-12-14', 'overdue': true, 'sla_risk': false,
          'exception': true, 'next_action': 'Selesaikan',
          'bucket': 'waiting', 'href': '/audit/plans/a2',
        },
      ],
    });
    expect(work.summary.waiting, 1);
    expect(work.summary.slaRisk, 1);
    expect(work.summary.exceptions, 1);
    expect(work.progress.percent, 50);
    expect(work.items.first.bucket, AuditHomeBucket.todo);
    expect(work.items.first.slaRisk, isTrue);
    expect(work.sortedItems.first.code, 'AP-2');
    expect(work.sortedItems.first.exception, isTrue);
  });
}
