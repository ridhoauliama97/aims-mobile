import 'package:aims_mobile/data/models/checklist_template.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses checklist template detail with versions and sections', () {
    final detail = ChecklistTemplateDetail.fromJson({
      'id': 't1',
      'code': 'DEMO-CHK',
      'name': 'Checklist Demo',
      'description': 'Demo',
      'current_version_id': 'v1',
      'versions': [
        {'id': 'v2', 'version_no': 2, 'status': 'draft'},
        {'id': 'v1', 'version_no': 1, 'status': 'published'},
      ],
      'selected_version': {
        'id': 'v2',
        'version_no': 2,
        'status': 'draft',
        'sections': [
          {
            'id': 's1',
            'section_no': '1',
            'title': 'Kepemimpinan',
            'sequence_no': 1,
            'items': [
              {
                'id': 'i1',
                'item_no': '1.1',
                'question_text': 'Apakah ada bukti?',
                'guidance': 'Periksa dokumen',
                'expected_evidence': 'Dokumen',
                'sequence_no': 1,
                'is_required': true,
                'iso_links': [
                  {
                    'id': 'link1',
                    'iso_requirement_id': 'req1',
                    'iso_requirement_version_id': null,
                  },
                ],
              },
            ],
          },
        ],
      },
    });

    expect(detail.id, 't1');
    expect(detail.hasDraft, isTrue);
    expect(detail.versions, hasLength(2));
    expect(detail.versions.first.isDraft, isTrue);
    expect(detail.selectedVersion!.sections.single.title, 'Kepemimpinan');
    final item = detail.selectedVersion!.sections.single.items.single;
    expect(item.questionText, 'Apakah ada bukti?');
    expect(item.guidance, 'Periksa dokumen');
    expect(item.isRequired, isTrue);
    expect(item.isoLinks.single.id, 'link1');
    expect(item.isoLinks.single.isoRequirementId, 'req1');
  });

  test('parses missing selected version and null section fields', () {
    final detail = ChecklistTemplateDetail.fromJson({
      'id': 't2',
      'code': 'X',
      'name': 'Kosong',
      'current_version_id': null,
      'versions': const [],
      'selected_version': {
        'id': 'v1',
        'version_no': 1,
        'status': 'draft',
        'sections': [
          {'id': 's1', 'section_no': null, 'title': 'Umum', 'items': []},
        ],
      },
    });

    expect(detail.hasDraft, isFalse);
    expect(detail.selectedVersion!.isDraft, isTrue);
    final section = detail.selectedVersion!.sections.single;
    expect(section.sectionNo, isNull);
    expect(section.sequenceNo, isNull);
    expect(section.items, isEmpty);
  });
}
