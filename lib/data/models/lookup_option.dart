class LookupOption {
  const LookupOption({
    required this.id,
    required this.label,
    this.subtitle,
    required this.raw,
  });

  factory LookupOption.fromRow(String path, Map<String, dynamic> row) {
    final resource = path.replaceFirst(RegExp(r'^/+'), '');
    final id = row['id'] as String? ?? '';
    switch (resource) {
      case 'users':
        return LookupOption(
          id: id,
          label: _pair(
            _text(row, 'username'),
            _text(row, 'display_name') ??
                _text(row, 'fullname') ??
                _text(row, 'full_name'),
          ),
          raw: row,
        );
      case 'employees':
        return LookupOption(
          id: id,
          label: _pair(
            _text(row, 'employee_number'),
            _text(row, 'full_name'),
          ),
          raw: row,
        );
      case 'organization-units':
        final depth = row['depth'] is num
            ? (row['depth'] as num).toInt()
            : int.tryParse('${row['depth']}') ?? 0;
        final shortId = id.length > 8 ? id.substring(0, 8) : id;
        final name = _text(row, 'name') ?? 'Unit $shortId';
        return LookupOption(id: id, label: '${'  ' * depth}$name', raw: row);
      case 'audit-programs':
        return LookupOption(
          id: id,
          label: _pair(_text(row, 'code'), _text(row, 'name')),
          raw: row,
        );
      case 'five-s-areas':
        return LookupOption(
          id: id,
          label: _pair(_text(row, 'area_code'), _text(row, 'area_name')),
          raw: row,
        );
      case 'p3-templates':
      case 'audit-checklist-templates':
        return LookupOption(
          id: id,
          label: _pair(_text(row, 'code'), _text(row, 'name')),
          subtitle: _version(row),
          raw: row,
        );
      case 'leader-standard-work':
        return LookupOption(
          id: id,
          label: _pair(_text(row, 'code'), _text(row, 'name')),
          raw: row,
        );
      default:
        return LookupOption(
          id: id,
          label: _text(row, 'name') ??
              _text(row, 'full_name') ??
              _text(row, 'code') ??
              id,
          raw: row,
        );
    }
  }

  final String id;
  final String label;
  final String? subtitle;
  final Map<String, dynamic> raw;
}

String? _text(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return null;
}

String _pair(String? left, String? right) {
  if (left == null) {
    return right ?? '';
  }
  if (right == null || right == left) {
    return left;
  }
  return '$left — $right';
}

String? _version(Map<String, dynamic> row) {
  for (final key in ['current_version_name', 'version_name']) {
    final value = _text(row, key);
    if (value != null) {
      return value;
    }
  }
  final number = row['version_no'];
  if (number is num) {
    return 'v$number';
  }
  if (number is String && number.trim().isNotEmpty) {
    return number.trim();
  }
  return null;
}
