class WorkflowAction {
  const WorkflowAction({
    required this.actionCode,
    required this.name,
    required this.toStateCode,
    required this.requiresComment,
    required this.requiresEvidence,
  });

  factory WorkflowAction.fromJson(Map<String, dynamic> json) {
    return WorkflowAction(
      actionCode: json['action_code'] as String,
      name: json['name'] as String?,
      toStateCode: json['to_state_code'] as String? ?? '',
      requiresComment: json['requires_comment'] as bool? ?? false,
      requiresEvidence: json['requires_evidence'] as bool? ?? false,
    );
  }

  final String actionCode;
  final String? name;
  final String toStateCode;
  final bool requiresComment;
  final bool requiresEvidence;

  Map<String, dynamic> toJson() => {
    'action_code': actionCode,
    'name': name,
    'to_state_code': toStateCode,
    'requires_comment': requiresComment,
    'requires_evidence': requiresEvidence,
  };
}
