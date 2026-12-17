class AppNotification {
  const AppNotification({
    required this.id,
    required this.notificationId,
    required this.notificationType,
    required this.title,
    required this.body,
    required this.sourceType,
    required this.sourceId,
    required this.createdAt,
    required this.readAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String? ?? '',
      notificationId: json['notification_id'] as String? ?? '',
      notificationType: json['notification_type'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      sourceType: json['source_type'] as String? ?? '',
      sourceId: json['source_id'] as String?,
      createdAt: _date(json['created_at']),
      readAt: _date(json['read_at']),
    );
  }

  final String id;
  final String notificationId;
  final String notificationType;
  final String title;
  final String body;
  final String sourceType;
  final String? sourceId;
  final DateTime? createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;
}

class NotificationSummaryData {
  const NotificationSummaryData({
    required this.unreadCount,
    required this.items,
  });

  factory NotificationSummaryData.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? const [];
    return NotificationSummaryData(
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      items: rawItems
          .whereType<Map>()
          .map(
            (row) => AppNotification.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList(growable: false),
    );
  }

  final int unreadCount;
  final List<AppNotification> items;
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

String? routeForNotificationSource(String? sourceType, String? sourceId) {
  if (sourceId == null || sourceId.isEmpty) {
    return null;
  }
  return switch (sourceType) {
    'finding' => '/capa/findings/$sourceId',
    'corrective_action' => '/capa/$sourceId',
    'audit_plan' => '/audits/$sourceId',
    'five_s_schedule' => '/five-s/schedules/$sourceId',
    'p3_schedule' => '/p3/schedules/$sourceId',
    _ => null,
  };
}
