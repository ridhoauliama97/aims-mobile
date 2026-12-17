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

class ChecklistTemplateDetail {
  const ChecklistTemplateDetail({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.currentVersionId,
    required this.versions,
    required this.selectedVersion,
  });

  factory ChecklistTemplateDetail.fromJson(Map<String, dynamic> json) {
    final rawVersions = json['versions'] as List? ?? const [];
    final rawSelected = json['selected_version'];
    return ChecklistTemplateDetail(
      id: json['id'] as String,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      currentVersionId: json['current_version_id'] as String?,
      versions: rawVersions
          .whereType<Map>()
          .map(
            (row) => ChecklistTemplateVersion.fromJson(
              Map<String, dynamic>.from(row),
            ),
          )
          .toList(growable: false),
      selectedVersion: rawSelected is Map
          ? ChecklistTemplateVersion.fromJson(
              Map<String, dynamic>.from(rawSelected),
            )
          : null,
    );
  }

  final String id;
  final String code;
  final String name;
  final String? description;
  final String? currentVersionId;
  final List<ChecklistTemplateVersion> versions;
  final ChecklistTemplateVersion? selectedVersion;

  bool get hasDraft => versions.any((version) => version.isDraft);
}

class ChecklistTemplateVersion {
  const ChecklistTemplateVersion({
    required this.id,
    required this.versionNo,
    required this.status,
    this.sections = const [],
  });

  factory ChecklistTemplateVersion.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sections'] as List? ?? const [];
    return ChecklistTemplateVersion(
      id: json['id'] as String,
      versionNo: (json['version_no'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? '',
      sections: rawSections
          .whereType<Map>()
          .map(
            (row) => ChecklistSection.fromJson(
              Map<String, dynamic>.from(row),
            ),
          )
          .toList(growable: false),
    );
  }

  final String id;
  final int versionNo;
  final String status;
  final List<ChecklistSection> sections;

  bool get isDraft => status == 'draft';

  String get statusLabel => switch (status) {
    'draft' => 'Draft',
    'published' => 'Published',
    'retired' => 'Retired',
    _ => status,
  };
}

class ChecklistSection {
  const ChecklistSection({
    required this.id,
    required this.sectionNo,
    required this.title,
    required this.sequenceNo,
    required this.items,
  });

  factory ChecklistSection.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? const [];
    return ChecklistSection(
      id: json['id'] as String,
      sectionNo: json['section_no']?.toString(),
      title: json['title'] as String? ?? '',
      sequenceNo: (json['sequence_no'] as num?)?.toInt(),
      items: rawItems
          .whereType<Map>()
          .map(
            (row) => ChecklistItem.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList(growable: false),
    );
  }

  final String id;
  final String? sectionNo;
  final String title;
  final int? sequenceNo;
  final List<ChecklistItem> items;
}

class ChecklistIsoLink {
  const ChecklistIsoLink({
    required this.id,
    required this.isoRequirementId,
    required this.isoRequirementVersionId,
  });

  factory ChecklistIsoLink.fromJson(Map<String, dynamic> json) {
    return ChecklistIsoLink(
      id: json['id'] as String? ?? '',
      isoRequirementId: json['iso_requirement_id'] as String? ?? '',
      isoRequirementVersionId: json['iso_requirement_version_id'] as String?,
    );
  }

  final String id;
  final String isoRequirementId;
  final String? isoRequirementVersionId;
}

class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.itemNo,
    required this.questionText,
    required this.guidance,
    required this.expectedEvidence,
    required this.sequenceNo,
    required this.isRequired,
    this.masterActivityId,
    this.isoLinks = const [],
  });

  factory ChecklistItem.fromJson(Map<String, dynamic> json) {
    final rawLinks = json['iso_links'] as List? ?? const [];
    return ChecklistItem(
      id: json['id'] as String,
      itemNo: json['item_no']?.toString(),
      questionText: json['question_text'] as String? ?? '',
      guidance: json['guidance'] as String?,
      expectedEvidence: json['expected_evidence'] as String?,
      sequenceNo: (json['sequence_no'] as num?)?.toInt(),
      isRequired: json['is_required'] as bool? ?? true,
      masterActivityId: json['master_activity_id'] as String?,
      isoLinks: rawLinks
          .whereType<Map>()
          .map(
            (row) =>
                ChecklistIsoLink.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList(growable: false),
    );
  }

  final String id;
  final String? itemNo;
  final String questionText;
  final String? guidance;
  final String? expectedEvidence;
  final int? sequenceNo;
  final bool isRequired;
  final String? masterActivityId;
  final List<ChecklistIsoLink> isoLinks;
}
