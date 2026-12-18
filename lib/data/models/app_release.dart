class AppReleaseInfo {
  const AppReleaseInfo({
    required this.versionName,
    required this.buildNumber,
    required this.downloadUrl,
    required this.notes,
    required this.releaseUrl,
    this.sizeBytes,
  });

  static final _buildPattern = RegExp(
    r'build[.\-_ ]?(\d+)',
    caseSensitive: false,
  );
  static final _versionPattern = RegExp(r'(\d+\.\d+\.\d+)');

  static AppReleaseInfo? tryParse(Map<String, dynamic> json) {
    final tag = json['tag_name'] as String? ?? '';
    final name = json['name'] as String? ?? '';
    final label = '$tag $name';
    final build = int.tryParse(_buildPattern.firstMatch(label)?.group(1) ?? '');
    if (build == null) {
      return null;
    }
    final versionName = _versionPattern.firstMatch(label)?.group(1) ?? '1.0.0';
    Map<String, dynamic>? asset;
    final assets = json['assets'];
    if (assets is List) {
      for (final row in assets.whereType<Map>()) {
        final map = Map<String, dynamic>.from(row);
        if (map['name'] == 'aims-mobile.apk') {
          asset = map;
          break;
        }
      }
    }
    final downloadUrl =
        asset?['browser_download_url'] as String? ??
        'https://github.com/ridhoauliama97/aims-mobile-releases/releases/latest/download/aims-mobile.apk';
    final size = asset?['size'];
    return AppReleaseInfo(
      versionName: versionName,
      buildNumber: build,
      downloadUrl: downloadUrl,
      notes: json['body'] as String? ?? '',
      releaseUrl: json['html_url'] as String? ?? '',
      sizeBytes: size is num ? size.toInt() : null,
    );
  }

  final String versionName;
  final int buildNumber;
  final String downloadUrl;
  final String notes;
  final String releaseUrl;
  final int? sizeBytes;
}
