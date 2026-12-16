import 'package:aims_mobile/data/models/template_readiness.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> detail({
  String status = 'published',
  List<dynamic>? criteria,
}) => {
  'selected_version': {
    'status': status,
    'criteria': criteria ??
        [
          {
            'acceptance_criteria': 'Sesuai standar',
            'evidence_required': true,
            'evidence_guidance': 'Foto bukti',
          },
        ],
  },
};

void main() {
  test('accepts a published complete template', () {
    expect(templateReadinessIssue(detail()), isNull);
    expect(
      templateReadinessIssue(
        detail(
          criteria: [
            {
              'acceptance_criteria': 'Ada',
              'evidence_required': false,
              'evidence_guidance': null,
            },
          ],
        ),
      ),
      isNull,
    );
  });

  test('rejects missing, draft, empty, and incomplete versions', () {
    expect(
      templateReadinessIssue(const {}),
      'Template belum memiliki versi.',
    );
    expect(
      templateReadinessIssue(detail(status: 'draft')),
      'Template belum diterbitkan.',
    );
    expect(
      templateReadinessIssue(detail(criteria: const [])),
      'Template belum memiliki kriteria.',
    );
    final issue = templateReadinessIssue(
      detail(
        criteria: [
          {
            'acceptance_criteria': '',
            'evidence_required': false,
            'evidence_guidance': null,
          },
          {
            'acceptance_criteria': 'Ada',
            'evidence_required': true,
            'evidence_guidance': '',
          },
        ],
      ),
    );
    expect(issue, contains('2 kriteria template'));
  });
}
