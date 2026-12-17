class FiveSTemplate {
  const FiveSTemplate({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.currentVersionId,
  });

  factory FiveSTemplate.fromJson(Map<String, dynamic> json) {
    return FiveSTemplate(
      id: json['id'] as String,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      currentVersionId: json['current_version_id'] as String?,
    );
  }

  final String id;
  final String code;
  final String name;
  final String? description;
  final String? currentVersionId;
}

class FiveSTemplateDetail {
  const FiveSTemplateDetail({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.currentVersionId,
    required this.versions,
    required this.domains,
    required this.selectedVersion,
  });

  factory FiveSTemplateDetail.fromJson(Map<String, dynamic> json) {
    final rawVersions = json['versions'] as List? ?? const [];
    final rawDomains = json['domains'] as List? ?? const [];
    final rawSelected = json['selected_version'];
    return FiveSTemplateDetail(
      id: json['id'] as String,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      currentVersionId: json['current_version_id'] as String?,
      versions: rawVersions
          .whereType<Map>()
          .map(
            (row) =>
                FiveSTemplateVersion.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList(growable: false),
      domains: rawDomains
          .whereType<Map>()
          .map(
            (row) => FiveSDomainRef.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList(growable: false),
      selectedVersion: rawSelected is Map
          ? FiveSTemplateVersion.fromJson(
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
  final List<FiveSTemplateVersion> versions;
  final List<FiveSDomainRef> domains;
  final FiveSTemplateVersion? selectedVersion;

  bool get hasDraft => versions.any((version) => version.isDraft);
}

class FiveSTemplateVersion {
  const FiveSTemplateVersion({
    required this.id,
    required this.versionNo,
    required this.status,
    required this.scoringConfig,
    this.criteria = const [],
  });

  factory FiveSTemplateVersion.fromJson(Map<String, dynamic> json) {
    final rawConfig = json['scoring_config'];
    final rawCriteria = json['criteria'] as List? ?? const [];
    return FiveSTemplateVersion(
      id: json['id'] as String,
      versionNo: (json['version_no'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? '',
      scoringConfig: rawConfig is Map
          ? Map<String, dynamic>.from(rawConfig)
          : null,
      criteria: rawCriteria
          .whereType<Map>()
          .map(
            (row) =>
                FiveSCriterion.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList(growable: false),
    );
  }

  final String id;
  final int versionNo;
  final String status;
  final Map<String, dynamic>? scoringConfig;
  final List<FiveSCriterion> criteria;

  bool get isDraft => status == 'draft';
}

class FiveSDomainRef {
  const FiveSDomainRef({
    required this.id,
    required this.code,
    required this.name,
  });

  factory FiveSDomainRef.fromJson(Map<String, dynamic> json) {
    return FiveSDomainRef(
      id: json['id'] as String,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }

  final String id;
  final String code;
  final String name;
}

class FiveSCriterion {
  const FiveSCriterion({
    required this.id,
    required this.domainId,
    required this.criterionNo,
    required this.description,
    required this.maxScore,
    required this.weight,
    required this.sequenceNo,
    required this.isRequired,
    required this.acceptanceCriteria,
    required this.evidenceRequired,
    required this.evidenceGuidance,
  });

  factory FiveSCriterion.fromJson(Map<String, dynamic> json) {
    return FiveSCriterion(
      id: json['id'] as String,
      domainId: json['five_s_domain_id'] as String? ?? '',
      criterionNo: json['criterion_no']?.toString(),
      description: json['description'] as String? ?? '',
      maxScore: _double(json['max_score']),
      weight: _double(json['weight']),
      sequenceNo: (json['sequence_no'] as num?)?.toInt(),
      isRequired: json['is_required'] as bool? ?? true,
      acceptanceCriteria: json['acceptance_criteria'] as String?,
      evidenceRequired: json['evidence_required'] as bool? ?? false,
      evidenceGuidance: json['evidence_guidance'] as String?,
    );
  }

  final String id;
  final String domainId;
  final String? criterionNo;
  final String description;
  final double? maxScore;
  final double? weight;
  final int? sequenceNo;
  final bool isRequired;
  final String? acceptanceCriteria;
  final bool evidenceRequired;
  final String? evidenceGuidance;
}

double? _double(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value);
  }
  return null;
}
