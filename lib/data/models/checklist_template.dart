class ChecklistTemplate {
  const ChecklistTemplate({
    required this.id,
    required this.code,
    required this.name,
    required this.currentVersionId,
  });

  factory ChecklistTemplate.fromJson(Map<String, dynamic> json) {
    return ChecklistTemplate(
      id: json['id'] as String,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      currentVersionId: json['current_version_id'] as String?,
    );
  }

  final String id;
  final String code;
  final String name;
  final String? currentVersionId;
}
