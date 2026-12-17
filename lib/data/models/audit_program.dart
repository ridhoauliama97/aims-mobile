class AuditProgram {
  const AuditProgram({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.periodStart,
    required this.periodEnd,
    required this.status,
    required this.organizationUnitId,
    required this.ownerEmployeeId,
    required this.programmeObjectives,
    required this.auditMethods,
    required this.reportingDestination,
  });

  factory AuditProgram.fromJson(Map<String, dynamic> json) {
    return AuditProgram(
      id: json['id'] as String,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      periodStart: _date(json['period_start']),
      periodEnd: _date(json['period_end']),
      status: json['status'] as String? ?? 'draft',
      organizationUnitId: json['organization_unit_id'] as String?,
      ownerEmployeeId: json['owner_employee_id'] as String?,
      programmeObjectives: json['programme_objectives'] as String?,
      auditMethods: json['audit_methods'] as String?,
      reportingDestination: json['reporting_destination'] as String?,
    );
  }

  final String id;
  final String code;
  final String name;
  final String? description;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final String status;
  final String? organizationUnitId;
  final String? ownerEmployeeId;
  final String? programmeObjectives;
  final String? auditMethods;
  final String? reportingDestination;

  bool get canActivate => status == 'draft';
  bool get canClose => status == 'active';
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
