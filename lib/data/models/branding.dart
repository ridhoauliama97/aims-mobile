class Branding {
  const Branding({
    required this.appName,
    required this.appSubtitle,
    required this.appDescription,
    required this.logoUrl,
  });

  factory Branding.fromJson(Map<String, dynamic> json) {
    return Branding(
      appName: json['app_name'] as String? ?? 'AIMS',
      appSubtitle: json['app_subtitle'] as String? ?? '',
      appDescription: json['app_description'] as String? ?? '',
      logoUrl: json['logo_url'] as String?,
    );
  }

  final String appName;
  final String appSubtitle;
  final String appDescription;
  final String? logoUrl;

  static const fallback = Branding(
    appName: 'AIMS',
    appSubtitle: 'Audit & Improvement Management System',
    appDescription: '',
    logoUrl: null,
  );
}
