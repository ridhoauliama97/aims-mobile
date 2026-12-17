class AdminRole {
  const AdminRole({required this.id, required this.code, required this.name});

  factory AdminRole.fromJson(Map<String, dynamic> json) => AdminRole(
    id: json['id'] as String? ?? '',
    code: json['code'] as String? ?? '',
    name: json['name'] as String? ?? '',
  );

  final String id;
  final String code;
  final String name;
}

class AdminEmployee {
  const AdminEmployee({
    required this.id,
    required this.code,
    required this.fullName,
    required this.positionTitle,
  });

  factory AdminEmployee.fromJson(Map<String, dynamic> json) => AdminEmployee(
    id: json['id'] as String? ?? '',
    code: json['code'] as String? ?? '',
    fullName: json['full_name'] as String? ?? '',
    positionTitle: json['position_title'] as String?,
  );

  final String id;
  final String code;
  final String fullName;
  final String? positionTitle;
}

class AdminUser {
  const AdminUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.email,
    required this.status,
    required this.authProvider,
    required this.lastLoginAt,
    required this.createdAt,
    required this.updatedAt,
    required this.roles,
    required this.employee,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'] as List? ?? const [];
    final rawEmployee = json['employee'];
    return AdminUser(
      id: json['id'] as String? ?? '',
      username: json['username'] as String? ?? '',
      displayName:
          json['display_name'] as String? ??
          json['fullname'] as String? ??
          '',
      email: json['email'] as String?,
      status: json['status'] as String? ?? '',
      authProvider: json['auth_provider'] as String?,
      lastLoginAt: _dateTime(json['last_login_at']),
      createdAt: _dateTime(json['created_at']),
      updatedAt: _dateTime(json['updated_at']),
      roles: rawRoles
          .whereType<Map>()
          .map((row) => AdminRole.fromJson(Map<String, dynamic>.from(row)))
          .toList(growable: false),
      employee: rawEmployee is Map
          ? AdminEmployee.fromJson(Map<String, dynamic>.from(rawEmployee))
          : null,
    );
  }

  final String id;
  final String username;
  final String displayName;
  final String? email;
  final String status;
  final String? authProvider;
  final DateTime? lastLoginAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<AdminRole> roles;
  final AdminEmployee? employee;

  bool get isActive => status == 'active';
}

class AdminOrgUnit {
  const AdminOrgUnit({
    required this.id,
    required this.unitType,
    required this.code,
    required this.name,
    required this.parentUnitId,
    required this.depth,
    required this.path,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AdminOrgUnit.fromJson(Map<String, dynamic> json) => AdminOrgUnit(
    id: json['id'] as String? ?? '',
    unitType: json['unit_type'] as String? ?? '',
    code: json['code'] as String? ?? '',
    name: json['name'] as String? ?? '',
    parentUnitId: json['parent_unit_id'] as String?,
    depth: _int(json['depth']),
    path: json['path'] as String?,
    isActive: json['is_active'] as bool? ?? true,
    createdAt: _dateTime(json['created_at']),
    updatedAt: _dateTime(json['updated_at']),
  );

  final String id;
  final String unitType;
  final String code;
  final String name;
  final String? parentUnitId;
  final int depth;
  final String? path;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}

const adminUnitTypes = <String>[
  'company',
  'plant',
  'division',
  'department',
  'section',
  'area',
];

const adminUnitTypeLabels = <String, String>{
  'company': 'Perusahaan',
  'plant': 'Pabrik',
  'division': 'Divisi',
  'department': 'Departemen',
  'section': 'Bagian',
  'area': 'Area',
};

String adminUnitTypeLabel(String type) => adminUnitTypeLabels[type] ?? type;

const adminAllowedParentTypes = <String, List<String>>{
  'company': [],
  'plant': ['company'],
  'division': ['plant'],
  'department': ['division'],
  'section': ['department'],
  'area': ['plant', 'department', 'section'],
};

DateTime? _dateTime(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

int _int(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse('$value') ?? 0;
}
