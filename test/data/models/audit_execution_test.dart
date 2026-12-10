import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses items with responses, evidence and findings', () {
    final execution = AuditExecution.fromJson({
      'id': 'e1',
      'execution_no': 'AE-2026-0001',
      'status': 'in_progress',
      'plan': {'id': 'p1', 'plan_no': 'AP-2026-0001', 'title': 'Audit QA', 'status': 'in_progress'},
      'items': [
        {
          'id': 'i1',
          'item_no': '1.1',
          'section_title': 'Kepemimpinan',
          'question_text': 'Apakah pemimpin menetapkan sasaran?',
          'guidance': 'Periksa rekaman rapat.',
          'response': {
            'id': 'r1',
            'response': 'non_comply',
            'remarks': 'Belum ada rekaman.',
            'responded_at': '2026-12-01T00:00:00.000Z',
          },
          'evidence_count': 2,
          'finding': {'id': 'f1', 'finding_no': 'F-1', 'status': 'open', 'title': 'Temuan'},
        },
        {
          'id': 'i2',
          'item_no': '2.1',
          'section_title': 'Operasi',
          'question_text': 'Apakah proses berjalan?',
          'response': null,
          'evidence_count': 0,
          'finding': null,
        },
      ],
    });

    expect(execution.plan.title, 'Audit QA');
    expect(execution.items.length, 2);
    expect(execution.items.first.response?.response, 'non_comply');
    expect(execution.items.first.finding?.findingNo, 'F-1');
    expect(execution.items.first.evidenceCount, 2);
    expect(execution.items.last.response, isNull);
    expect(execution.toJson()['items'][0]['response']['response'], 'non_comply');
  });

  test('keeps missing optional fields null', () {
    final execution = AuditExecution.fromJson({
      'id': 'e2',
      'status': 'in_progress',
      'plan': {'id': 'p2', 'plan_no': 'AP-2', 'title': 'Audit', 'status': 'in_progress'},
      'items': [
        {
          'id': 'i3',
          'question_text': 'Pertanyaan',
          'evidence_count': 0,
        },
      ],
    });

    expect(execution.executionNo, isNull);
    expect(execution.items.single.itemNo, isNull);
    expect(execution.items.single.sectionTitle, isNull);
    expect(execution.items.single.guidance, isNull);
    expect(execution.items.single.response, isNull);
    expect(execution.items.single.finding, isNull);
  });
}
