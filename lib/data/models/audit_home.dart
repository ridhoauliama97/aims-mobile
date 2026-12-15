enum AuditHomeBucket { todo, waiting }

class AuditHomeItem {
  const AuditHomeItem({
    required this.id,
    required this.code,
    required this.title,
    required this.status,
    required this.dueDate,
    required this.overdue,
    required this.nextAction,
    required this.bucket,
    required this.href,
  });

  factory AuditHomeItem.fromJson(Map<String, dynamic> json) {
    final due = json['due_date'] as String?;
    return AuditHomeItem(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
      dueDate: due == null ? null : DateTime.tryParse(due),
      overdue: json['overdue'] as bool? ?? false,
      nextAction: json['next_action'] as String? ?? '',
      bucket: json['bucket'] == 'waiting'
          ? AuditHomeBucket.waiting
          : AuditHomeBucket.todo,
      href: json['href'] as String? ?? '',
    );
  }

  final String id;
  final String code;
  final String title;
  final String status;
  final DateTime? dueDate;
  final bool overdue;
  final String nextAction;
  final AuditHomeBucket bucket;
  final String href;
}

class AuditHomeSummary {
  const AuditHomeSummary({
    required this.todo,
    required this.waiting,
    required this.overdue,
    required this.total,
  });

  factory AuditHomeSummary.fromJson(Map<String, dynamic> json) {
    return AuditHomeSummary(
      todo: _int(json['todo']),
      waiting: _int(json['waiting']),
      overdue: _int(json['overdue']),
      total: _int(json['total']),
    );
  }

  final int todo;
  final int waiting;
  final int overdue;
  final int total;
}

class AuditHome {
  const AuditHome({required this.summary, required this.items});

  factory AuditHome.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'];
    final items = json['items'];
    return AuditHome(
      summary: summary is Map
          ? AuditHomeSummary.fromJson(Map<String, dynamic>.from(summary))
          : const AuditHomeSummary(todo: 0, waiting: 0, overdue: 0, total: 0),
      items: items is List
          ? [
              for (final item in items)
                if (item is Map)
                  AuditHomeItem.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
    );
  }

  static const empty = AuditHome(
    summary: AuditHomeSummary(todo: 0, waiting: 0, overdue: 0, total: 0),
    items: [],
  );

  final AuditHomeSummary summary;
  final List<AuditHomeItem> items;

  List<AuditHomeItem> get sortedItems {
    final sorted = [...items];
    sorted.sort((a, b) {
      if (a.overdue != b.overdue) {
        return a.overdue ? -1 : 1;
      }
      final aDue = a.dueDate;
      final bDue = b.dueDate;
      if (aDue == null && bDue != null) {
        return 1;
      }
      if (aDue != null && bDue == null) {
        return -1;
      }
      if (aDue != null && bDue != null) {
        final byDate = aDue.compareTo(bDue);
        if (byDate != 0) {
          return byDate;
        }
      }
      return a.code.compareTo(b.code);
    });
    return sorted;
  }
}

int _int(Object? value) => value is num ? value.toInt() : 0;
