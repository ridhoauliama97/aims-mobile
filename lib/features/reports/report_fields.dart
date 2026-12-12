import '../../data/models/report_center.dart';

enum ReportFieldKind { organizationUnit, date, status, auditProgram, text }

class ReportField {
  const ReportField({
    required this.name,
    required this.kind,
    required this.required,
  });

  final String name;
  final ReportFieldKind kind;
  final bool required;
}

const reportStatusOptions = [
  'completed',
  'closed',
  'submitted',
  'in_progress',
  'draft',
  'approved',
  'cancelled',
  'inactive',
];

List<ReportField> reportFieldsFor(ReportCatalogItem item) => [
  for (final param in item.params)
    ReportField(
      name: param.name,
      kind: _kindFor(param.name),
      required: param.required,
    ),
];

ReportFieldKind _kindFor(String name) => switch (name) {
  'organization_unit_id' => ReportFieldKind.organizationUnit,
  'period_start' || 'period_end' => ReportFieldKind.date,
  'status' => ReportFieldKind.status,
  'audit_program_id' => ReportFieldKind.auditProgram,
  _ => ReportFieldKind.text,
};

Map<String, String?> defaultReportValues(
  List<ReportField> fields, {
  required DateTime now,
}) {
  return {
    for (final field in fields)
      field.name: switch (field.kind) {
        ReportFieldKind.organizationUnit ||
        ReportFieldKind.auditProgram ||
        ReportFieldKind.text => null,
        ReportFieldKind.date => formatReportDate(
          field.name == 'period_start'
              ? DateTime(now.year, 1, 1)
              : DateTime(now.year, 12, 31),
        ),
        ReportFieldKind.status => 'completed',
      },
  };
}

String? validateReportValues(
  List<ReportField> fields,
  Map<String, String?> values,
) {
  for (final field in fields) {
    if (!field.required) {
      continue;
    }
    final value = values[field.name];
    if (value != null && value.trim().isNotEmpty) {
      continue;
    }
    return switch (field.kind) {
      ReportFieldKind.organizationUnit => 'Unit organisasi wajib dipilih.',
      ReportFieldKind.date => field.name == 'period_start'
          ? 'Periode mulai wajib diisi.'
          : 'Periode akhir wajib diisi.',
      ReportFieldKind.status => 'Status wajib dipilih.',
      ReportFieldKind.auditProgram => 'Program audit wajib dipilih.',
      ReportFieldKind.text => '${field.name} wajib diisi.',
    };
  }
  return null;
}

Map<String, dynamic> reportPayload(Map<String, String?> values) => {
  for (final entry in values.entries)
    if (entry.value != null && entry.value!.trim().isNotEmpty)
      entry.key: entry.value,
};

String formatReportDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-$month-$day';
}
