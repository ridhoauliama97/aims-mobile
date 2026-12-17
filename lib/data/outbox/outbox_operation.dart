enum OutboxModule { audit, fiveS, p3, capa, finding }

enum OutboxKind { respond, evidence, finding, fiveSItem, p3Item, capaField }

class OutboxOperation {
  const OutboxOperation({
    required this.id,
    required this.kind,
    required this.executionId,
    required this.entityId,
    required this.createdAt,
    this.module = OutboxModule.audit,
    this.payload = const {},
    this.mediaPath,
    this.fileName,
    this.contentType,
    this.idempotencyKey,
    this.evidenceRole,
    this.attempts = 0,
    this.lastError,
    this.failed = false,
  });

  factory OutboxOperation.fromJson(Map<String, dynamic> json) {
    return OutboxOperation(
      id: json['id'] as String,
      kind: OutboxKind.values.byName(json['kind'] as String),
      module: OutboxModule.values.byName(
        json['module'] as String? ?? OutboxModule.audit.name,
      ),
      executionId: json['execution_id'] as String,
      entityId: json['entity_id'] as String,
      payload: Map<String, dynamic>.from(json['payload'] as Map? ?? const {}),
      mediaPath: json['media_path'] as String?,
      fileName: json['file_name'] as String?,
      contentType: json['content_type'] as String?,
      idempotencyKey: json['idempotency_key'] as String?,
      evidenceRole: json['evidence_role'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      attempts: json['attempts'] as int? ?? 0,
      lastError: json['last_error'] as String?,
      failed: json['failed'] as bool? ?? false,
    );
  }

  final String id;
  final OutboxKind kind;
  final OutboxModule module;
  final String executionId;
  final String entityId;
  final Map<String, dynamic> payload;
  final String? mediaPath;
  final String? fileName;
  final String? contentType;
  final String? idempotencyKey;
  final String? evidenceRole;
  final DateTime createdAt;
  final int attempts;
  final String? lastError;
  final bool failed;

  OutboxOperation copyWith({
    Map<String, dynamic>? payload,
    int? attempts,
    String? lastError,
    bool? failed,
    bool clearError = false,
  }) {
    return OutboxOperation(
      id: id,
      kind: kind,
      module: module,
      executionId: executionId,
      entityId: entityId,
      payload: payload ?? this.payload,
      mediaPath: mediaPath,
      fileName: fileName,
      contentType: contentType,
      idempotencyKey: idempotencyKey,
      evidenceRole: evidenceRole,
      createdAt: createdAt,
      attempts: attempts ?? this.attempts,
      lastError: clearError ? null : (lastError ?? this.lastError),
      failed: failed ?? this.failed,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'module': module.name,
    'execution_id': executionId,
    'entity_id': entityId,
    'payload': payload,
    'media_path': mediaPath,
    'file_name': fileName,
    'content_type': contentType,
    'idempotency_key': idempotencyKey,
    'evidence_role': evidenceRole,
    'created_at': createdAt.toIso8601String(),
    'attempts': attempts,
    'last_error': lastError,
    'failed': failed,
  };
}
