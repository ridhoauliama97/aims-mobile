import 'audit_home.dart';

class HomeWorkSummary {
  const HomeWorkSummary({
    this.myTasks = 0,
    this.overdue = 0,
    this.slaRisk = 0,
    this.myApprovals = 0,
    this.exceptions = 0,
  });

  factory HomeWorkSummary.fromJson(Map<String, dynamic> json) => HomeWorkSummary(
    myTasks: _int(json['my_tasks']),
    overdue: _int(json['overdue']),
    slaRisk: _int(json['sla_risk']),
    myApprovals: _int(json['my_approvals']),
    exceptions: _int(json['exceptions']),
  );

  final int myTasks;
  final int overdue;
  final int slaRisk;
  final int myApprovals;
  final int exceptions;
}

class HomeWorkTask {
  const HomeWorkTask({
    required this.type,
    required this.id,
    required this.code,
    required this.title,
    required this.status,
    required this.module,
    required this.overdue,
    required this.slaRisk,
    required this.nextAction,
    this.dueDate,
    this.requesterName,
  });

  factory HomeWorkTask.fromJson(Map<String, dynamic> json) {
    final requester = json['requester'];
    final name = requester is Map ? requester['name'] as String? : null;
    return HomeWorkTask(
      type: json['type'] as String? ?? '',
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
      module: json['module'] as String? ?? '',
      dueDate: _date(json['due_date']),
      overdue: json['overdue'] as bool? ?? false,
      slaRisk: json['sla_risk'] as bool? ?? false,
      nextAction: json['next_action'] as String? ?? '',
      requesterName: name,
    );
  }

  final String type;
  final String id;
  final String code;
  final String title;
  final String status;
  final String module;
  final DateTime? dueDate;
  final bool overdue;
  final bool slaRisk;
  final String nextAction;
  final String? requesterName;

  String? get route => switch (type) {
    'corrective_action' => '/capa/$id',
    'finding' => '/capa/findings/$id',
    'document' => null,
    _ => null,
  };
}

class HomeApprovalItem {
  const HomeApprovalItem({
    required this.type,
    required this.id,
    required this.code,
    required this.title,
    required this.href,
    this.requesterName,
  });

  factory HomeApprovalItem.fromJson(Map<String, dynamic> json) {
    final requester = json['requester'];
    return HomeApprovalItem(
      type: json['type'] as String? ?? '',
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      href: json['href'] as String? ?? '',
      requesterName: requester is Map ? requester['name'] as String? : null,
    );
  }

  final String type;
  final String id;
  final String code;
  final String title;
  final String href;
  final String? requesterName;

  String? get route => switch (type) {
    'corrective_action' => '/capa/$id',
    'finding' => '/capa/findings/$id',
    _ => null,
  };
}

class HomeExceptionItem {
  const HomeExceptionItem({
    required this.id,
    required this.code,
    required this.title,
    this.href = '',
    this.detail,
  });

  factory HomeExceptionItem.fromJson(Map<String, dynamic> json) =>
      HomeExceptionItem(
        id: json['id'] as String? ?? '',
        code: json['code'] as String? ?? '',
        title: json['title'] as String? ?? '',
        href: json['href'] as String? ?? '',
        detail: json['detail'] as String?,
      );

  final String id;
  final String code;
  final String title;
  final String href;
  final String? detail;

  String? get route => routeForWebHref(href);
}

String? routeForWebHref(String href) {
  if (href.startsWith('/corrective-actions/')) {
    return '/capa/${href.substring('/corrective-actions/'.length)}';
  }
  if (href.startsWith('/findings/')) {
    return '/capa/findings/${href.substring('/findings/'.length)}';
  }
  if (href.startsWith('/audit/plans/')) {
    return '/audits/${href.substring('/audit/plans/'.length)}';
  }
  return null;
}

class HomeExceptionCategory {
  const HomeExceptionCategory({
    required this.key,
    required this.label,
    required this.count,
    required this.items,
  });

  factory HomeExceptionCategory.fromJson(Map<String, dynamic> json) =>
      HomeExceptionCategory(
        key: json['key'] as String? ?? '',
        label: json['label'] as String? ?? '',
        count: _int(json['count']),
        items: _list(json['items'], HomeExceptionItem.fromJson),
      );

  final String key;
  final String label;
  final int count;
  final List<HomeExceptionItem> items;
}

class HomeApprovals {
  const HomeApprovals({this.total = 0, this.items = const []});

  factory HomeApprovals.fromJson(Map<String, dynamic> json) => HomeApprovals(
    total: _int(json['total']),
    items: _list(json['items'], HomeApprovalItem.fromJson),
  );

  final int total;
  final List<HomeApprovalItem> items;
}

class HomeExceptions {
  const HomeExceptions({this.total = 0, this.categories = const []});

  factory HomeExceptions.fromJson(Map<String, dynamic> json) => HomeExceptions(
    total: _int(json['total']),
    categories: _list(json['categories'], HomeExceptionCategory.fromJson),
  );

  final int total;
  final List<HomeExceptionCategory> categories;
}

class HomeTargetActual {
  const HomeTargetActual({
    required this.id,
    required this.kpiCode,
    required this.kpiName,
    this.target,
    this.actual,
    this.achievement,
    this.rag,
  });

  factory HomeTargetActual.fromJson(Map<String, dynamic> json) =>
      HomeTargetActual(
        id: json['id'] as String? ?? '',
        kpiCode: json['kpi_code'] as String? ?? '',
        kpiName: json['kpi_name'] as String? ?? '',
        target: _number(json['target']),
        actual: _number(json['actual']),
        achievement: _number(json['achievement']),
        rag: json['rag'] as String?,
      );

  final String id;
  final String kpiCode;
  final String kpiName;
  final double? target;
  final double? actual;
  final double? achievement;
  final String? rag;
}

class HomeWork {
  const HomeWork({
    this.summary = const HomeWorkSummary(),
    this.tasks = const [],
    this.slaRiskTasks = const [],
    this.approvals = const HomeApprovals(),
    this.exceptions = const HomeExceptions(),
    this.targets = const [],
    this.audit = AuditHome.empty,
  });

  factory HomeWork.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'];
    final approvals = json['approvals'];
    final exceptions = json['exceptions'];
    final audit = json['audit'];
    return HomeWork(
      summary: summary is Map
          ? HomeWorkSummary.fromJson(Map<String, dynamic>.from(summary))
          : const HomeWorkSummary(),
      tasks: _list(json['my_tasks'], HomeWorkTask.fromJson),
      slaRiskTasks: _list(json['sla_risk'], HomeWorkTask.fromJson),
      approvals: approvals is Map
          ? HomeApprovals.fromJson(Map<String, dynamic>.from(approvals))
          : const HomeApprovals(),
      exceptions: exceptions is Map
          ? HomeExceptions.fromJson(Map<String, dynamic>.from(exceptions))
          : const HomeExceptions(),
      targets: _list(json['target_vs_actual'], HomeTargetActual.fromJson),
      audit: audit is Map
          ? AuditHome.fromJson(Map<String, dynamic>.from(audit))
          : AuditHome.empty,
    );
  }

  final HomeWorkSummary summary;
  final List<HomeWorkTask> tasks;
  final List<HomeWorkTask> slaRiskTasks;
  final HomeApprovals approvals;
  final HomeExceptions exceptions;
  final List<HomeTargetActual> targets;
  final AuditHome audit;
}

List<T> _list<T>(Object? value, T Function(Map<String, dynamic>) parse) {
  if (value is! List) {
    return <T>[];
  }
  return value
      .whereType<Map>()
      .map((row) => parse(Map<String, dynamic>.from(row)))
      .toList(growable: false);
}

int _int(Object? value) => value is num ? value.toInt() : 0;

double? _number(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value);
  }
  return null;
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
