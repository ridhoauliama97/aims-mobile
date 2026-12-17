class SavedView {
  const SavedView({
    required this.id,
    required this.scope,
    required this.name,
    required this.search,
    required this.filters,
    required this.isShared,
  });

  factory SavedView.fromJson(Map<String, dynamic> json) {
    final rawFilters = json['filters'];
    return SavedView(
      id: json['id'] as String? ?? '',
      scope: json['scope'] as String? ?? '',
      name: json['name'] as String? ?? '',
      search: json['search'] as String? ?? '',
      filters: rawFilters is Map
          ? {
              for (final entry in rawFilters.entries)
                '${entry.key}': '${entry.value}',
            }
          : const {},
      isShared: json['is_shared'] as bool? ?? false,
    );
  }

  final String id;
  final String scope;
  final String name;
  final String search;
  final Map<String, String> filters;
  final bool isShared;
}

class WorkspaceFavorite {
  const WorkspaceFavorite({
    required this.id,
    required this.href,
    required this.title,
  });

  factory WorkspaceFavorite.fromJson(Map<String, dynamic> json) {
    return WorkspaceFavorite(
      id: json['id'] as String? ?? '',
      href: json['href'] as String? ?? '',
      title: json['title'] as String? ?? '',
    );
  }

  final String id;
  final String href;
  final String title;
}
