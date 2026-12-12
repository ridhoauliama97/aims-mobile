class ReportEndpoint {
  const ReportEndpoint({
    required this.id,
    required this.name,
    required this.systemCode,
    required this.mode,
    required this.baseUrl,
  });

  factory ReportEndpoint.fromJson(Map<String, dynamic> json) {
    return ReportEndpoint(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      systemCode: json['system_code'] as String? ?? '',
      mode: json['endpoint_mode'] as String? ?? '',
      baseUrl: json['base_url'] as String? ?? '',
    );
  }

  final String id;
  final String name;
  final String systemCode;
  final String mode;
  final String baseUrl;
}

class ReportCatalogItem {
  const ReportCatalogItem({
    required this.endpointId,
    required this.type,
    required this.title,
    this.category,
    this.params = const [],
  });

  factory ReportCatalogItem.fromJson(
    Map<String, dynamic> json, {
    String endpointId = '',
  }) {
    return ReportCatalogItem(
      endpointId: endpointId,
      type: json['type'] as String? ?? '',
      title: json['title'] as String? ?? '',
      category: json['category'] as String?,
      params: (json['params'] as List? ?? const [])
          .whereType<Map>()
          .map((row) => ReportParam.fromJson(Map<String, dynamic>.from(row)))
          .toList(growable: false),
    );
  }

  final String endpointId;
  final String type;
  final String title;
  final String? category;
  final List<ReportParam> params;
}

class ReportParam {
  const ReportParam({
    required this.name,
    this.label,
    this.kind,
    required this.required,
    this.options = const [],
  });

  factory ReportParam.fromJson(Map<String, dynamic> json) {
    return ReportParam(
      name: json['name'] as String,
      label: json['label'] as String?,
      kind: json['kind'] as String?,
      required: json['required'] as bool? ?? false,
      options: (json['options'] as List? ?? const [])
          .whereType<Map>()
          .map((row) => ReportParamOption.fromJson(Map<String, dynamic>.from(row)))
          .toList(growable: false),
    );
  }

  final String name;
  final String? label;
  final String? kind;
  final bool required;
  final List<ReportParamOption> options;
}

class ReportParamOption {
  const ReportParamOption({required this.value, required this.label});

  factory ReportParamOption.fromJson(Map<String, dynamic> json) {
    return ReportParamOption(
      value: json['value'] as String? ?? '',
      label: json['label'] as String? ?? '',
    );
  }

  final String value;
  final String label;
}

class ReportJob {
  const ReportJob({
    required this.id,
    required this.type,
    required this.status,
    this.progress,
    this.fileName,
    this.sizeBytes,
  });

  factory ReportJob.fromJson(Map<String, dynamic> json) {
    final result = json['result'];
    final resultMap = result is Map ? Map<String, dynamic>.from(result) : const {};
    return ReportJob(
      id: json['id'] as String? ?? json['job_id'] as String? ?? '',
      type: json['type'] as String? ?? '',
      status: json['status'] as String? ?? '',
      progress: json['progress'] as int?,
      fileName: resultMap['fileName'] as String?,
      sizeBytes: resultMap['size'] as int?,
    );
  }

  final String id;
  final String type;
  final String status;
  final int? progress;
  final String? fileName;
  final int? sizeBytes;

  bool get isDone => status == 'completed' || status == 'succeeded';

  bool get isFailed => status == 'failed' || status == 'error';
}
