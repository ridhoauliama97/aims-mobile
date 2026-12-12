import 'package:aims_mobile/data/models/report_center.dart';
import 'package:aims_mobile/features/reports/report_fields.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('maps the five live parameter families', () {
    final item = reportCatalogItemFixture(
      params: const [
        ReportParam(
          name: 'organization_unit_id',
          label: null,
          kind: null,
          required: true,
          options: [],
        ),
        ReportParam(
          name: 'period_start',
          label: null,
          kind: null,
          required: true,
          options: [],
        ),
        ReportParam(
          name: 'period_end',
          label: null,
          kind: null,
          required: true,
          options: [],
        ),
        ReportParam(
          name: 'status',
          label: null,
          kind: null,
          required: true,
          options: [],
        ),
        ReportParam(
          name: 'audit_program_id',
          label: null,
          kind: null,
          required: true,
          options: [],
        ),
      ],
    );
    expect(reportFieldsFor(item).map((field) => field.kind), [
      ReportFieldKind.organizationUnit,
      ReportFieldKind.date,
      ReportFieldKind.date,
      ReportFieldKind.status,
      ReportFieldKind.auditProgram,
    ]);
  });

  test('defaults status and the current year', () {
    final values = defaultReportValues(
      const [
        ReportField(
          name: 'period_start',
          kind: ReportFieldKind.date,
          required: true,
        ),
        ReportField(
          name: 'period_end',
          kind: ReportFieldKind.date,
          required: true,
        ),
        ReportField(
          name: 'status',
          kind: ReportFieldKind.status,
          required: true,
        ),
      ],
      now: DateTime.utc(2026, 12, 12),
    );
    expect(values, {
      'period_start': '2026-01-01',
      'period_end': '2026-12-31',
      'status': 'completed',
    });
  });

  test('required unit blocks validation', () {
    const fields = [
      ReportField(
        name: 'organization_unit_id',
        kind: ReportFieldKind.organizationUnit,
        required: true,
      ),
    ];
    expect(
      validateReportValues(fields, const {}),
      'Unit organisasi wajib dipilih.',
    );
    expect(
      validateReportValues(fields, const {'organization_unit_id': 'u1'}),
      isNull,
    );
  });

  test('status options cover the web general set', () {
    expect(reportStatusOptions, [
      'draft',
      'open',
      'active',
      'in_progress',
      'completed',
      'approved',
      'cancelled',
      'inactive',
    ]);
  });

  test('payload sends the selected values verbatim', () {
    expect(
      reportPayload(const {
        'organization_unit_id': 'u1',
        'status': 'completed',
      }),
      {'organization_unit_id': 'u1', 'status': 'completed'},
    );
  });
}
