class EntityComment {
  const EntityComment({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.body,
    required this.authorUserId,
    required this.authorName,
    required this.authorUsername,
    required this.createdAt,
  });

  factory EntityComment.fromJson(Map<String, dynamic> json) {
    return EntityComment(
      id: json['id'] as String? ?? '',
      entityType: json['entity_type'] as String? ?? '',
      entityId: json['entity_id'] as String? ?? '',
      body: json['body'] as String? ?? '',
      authorUserId: json['author_user_id'] as String? ?? '',
      authorName: json['author_name'] as String? ?? 'Pengguna',
      authorUsername: json['author_username'] as String? ?? '',
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  final String id;
  final String entityType;
  final String entityId;
  final String body;
  final String authorUserId;
  final String authorName;
  final String authorUsername;
  final DateTime? createdAt;
}
