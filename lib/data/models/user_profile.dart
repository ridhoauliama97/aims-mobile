class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.fullname,
    required this.email,
    required this.phone,
    required this.division,
    required this.company,
    required this.avatarUrl,
    required this.signatureUrl,
    required this.roles,
    required this.permissions,
    required this.scopeKind,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      username: json['username'] as String,
      fullname: json['fullname'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      division: json['division'] as String?,
      company: json['company'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      signatureUrl: json['signature_url'] as String?,
      roles: _strings(json['roles']),
      permissions: _strings(json['permissions']),
      scopeKind: json['scope_kind'] as String? ?? 'none',
    );
  }

  final String id;
  final String username;
  final String fullname;
  final String? email;
  final String? phone;
  final String? division;
  final String? company;
  final String? avatarUrl;
  final String? signatureUrl;
  final List<String> roles;
  final List<String> permissions;
  final String scopeKind;

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'fullname': fullname,
    'email': email,
    'phone': phone,
    'division': division,
    'company': company,
    'avatar_url': avatarUrl,
    'signature_url': signatureUrl,
    'roles': roles,
    'permissions': permissions,
    'scope_kind': scopeKind,
  };

  static List<String> _strings(Object? value) {
    if (value is List) {
      return value.whereType<String>().toList(growable: false);
    }
    return const [];
  }
}
