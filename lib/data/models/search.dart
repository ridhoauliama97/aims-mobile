class AppSearchHit {
  const AppSearchHit({
    required this.id,
    required this.code,
    required this.title,
    required this.href,
  });

  factory AppSearchHit.fromJson(Map<String, dynamic> json) {
    return AppSearchHit(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      href: json['href'] as String? ?? '',
    );
  }

  final String id;
  final String code;
  final String title;
  final String href;
}

class AppSearchGroup {
  const AppSearchGroup({
    required this.key,
    required this.label,
    required this.hits,
  });

  factory AppSearchGroup.fromJson(Map<String, dynamic> json) {
    final rawHits = json['hits'] as List? ?? const [];
    return AppSearchGroup(
      key: json['key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      hits: rawHits
          .whereType<Map>()
          .map(
            (row) => AppSearchHit.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList(growable: false),
    );
  }

  final String key;
  final String label;
  final List<AppSearchHit> hits;
}
