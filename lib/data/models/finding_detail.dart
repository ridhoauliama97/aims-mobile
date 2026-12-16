import 'finding.dart';
import 'workflow_action.dart';

const _capaAcceptingStatuses = {
  'assigned',
  'action_planned',
  'in_progress',
  'rejected',
};

const _editableStatuses = {
  'open',
  'assigned',
  'action_planned',
  'in_progress',
  'rejected',
  'reopened',
};

class FindingDetail {
  const FindingDetail({
    required this.summary,
    required this.actions,
    this.description,
    this.conditionFound,
    this.criteria,
    this.causeSummary,
    this.impact,
    this.recommendation,
  });

  factory FindingDetail.fromJson(Map<String, dynamic> json) {
    final details = json['details'];
    final row = details is Map ? Map<String, dynamic>.from(details) : null;
    return FindingDetail(
      summary: Finding.fromJson(json),
      actions: _list(json['actions'], WorkflowAction.fromJson),
      description: row?['description'] as String?,
      conditionFound: row?['condition_found'] as String?,
      criteria: row?['criteria'] as String?,
      causeSummary: row?['cause_summary'] as String?,
      impact: row?['impact'] as String?,
      recommendation: row?['recommendation'] as String?,
    );
  }

  final Finding summary;
  final List<WorkflowAction> actions;
  final String? description;
  final String? conditionFound;
  final String? criteria;
  final String? causeSummary;
  final String? impact;
  final String? recommendation;

  String get id => summary.id;

  bool get canAddCapa => _capaAcceptingStatuses.contains(summary.status);

  bool get isEditable => _editableStatuses.contains(summary.status);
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
