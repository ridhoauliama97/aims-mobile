class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.actorUserId,
    required this.outcome,
    required this.occurredAt,
  });

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) {
    return AuditLogEntry(
      id: json['id'] as String? ?? '',
      action: json['action'] as String? ?? '',
      entityType: json['entity_type'] as String? ?? '',
      entityId: json['entity_id'] as String?,
      actorUserId: json['actor_user_id'] as String?,
      outcome: json['outcome'] as String?,
      occurredAt: json['occurred_at'] is String
          ? DateTime.tryParse(json['occurred_at'] as String)
          : null,
    );
  }

  final String id;
  final String action;
  final String entityType;
  final String? entityId;
  final String? actorUserId;
  final String? outcome;
  final DateTime? occurredAt;
}
