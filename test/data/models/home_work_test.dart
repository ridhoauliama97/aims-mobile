import 'package:aims_mobile/data/models/home_work.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses universal home payload', () {
    final work = HomeWork.fromJson({
      'summary': {
        'my_tasks': 2,
        'overdue': 1,
        'sla_risk': 1,
        'my_approvals': 1,
        'exceptions': 2,
      },
      'my_tasks': [
        {
          'type': 'corrective_action',
          'id': 'c1',
          'code': 'CAPA-1',
          'title': 'Perbaiki',
          'status': 'implementation',
          'overdue': true,
          'next_action': 'Lengkapi bukti',
          'due_date': '2026-12-20',
        },
      ],
      'sla_risk': [
        {
          'type': 'finding',
          'id': 'f1',
          'code': 'FND-1',
          'title': 'Temuan',
          'status': 'assigned',
        },
      ],
      'approvals': {
        'total': 1,
        'items': [
          {
            'type': 'finding',
            'id': 'f1',
            'code': 'FND-1',
            'title': 'Temuan',
            'href': '/findings/f1',
            'requester': {'name': 'Auditor'},
          },
        ],
      },
      'exceptions': {
        'total': 2,
        'categories': [
          {
            'key': 'overdue_capa',
            'label': 'CAPA terlambat',
            'count': 2,
            'items': [
              {
                'id': 'c1',
                'code': 'CAPA-1',
                'title': 'Perbaiki',
                'href': '/corrective-actions/c1',
              },
            ],
          },
        ],
      },
      'target_vs_actual': [
        {
          'id': 'k1',
          'kpi_code': 'KPI-1',
          'kpi_name': 'Ketepatan',
          'target': '100',
          'actual': 90,
          'achievement': 0.9,
          'rag': 'amber',
        },
      ],
      'audit': {
        'summary': {
          'todo': 1,
          'waiting': 0,
          'overdue': 0,
          'sla_risk': 0,
          'exceptions': 0,
          'total': 1,
        },
        'items': [],
        'progress': {'target': 4, 'actual': 2, 'percent': 50},
      },
    });

    expect(work.summary.myApprovals, 1);
    expect(work.tasks.single.route, '/capa/c1');
    expect(work.tasks.single.overdue, isTrue);
    expect(work.slaRiskTasks.single.route, '/capa/findings/f1');
    expect(work.approvals.items.single.requesterName, 'Auditor');
    expect(work.exceptions.categories.single.items.single.route, '/capa/c1');
    expect(work.targets.single.target, 100);
    expect(work.audit.progress.percent, 50);
  });
}
