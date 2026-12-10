import '../../data/models/audit_execution.dart';

class SubmitGuardResult {
  const SubmitGuardResult({
    required this.allowed,
    required this.unanswered,
    required this.pending,
    this.reason,
  });

  final bool allowed;
  final int unanswered;
  final int pending;
  final String? reason;
}

abstract final class SubmitGuard {
  static SubmitGuardResult canSubmit({
    required AuditExecution execution,
    required int pendingCount,
  }) {
    final unanswered = execution.items.where((item) => item.response == null).length;
    if (pendingCount > 0) {
      return SubmitGuardResult(
        allowed: false,
        unanswered: unanswered,
        pending: pendingCount,
        reason: 'Sinkronkan dulu sebelum mengajukan audit.',
      );
    }
    return SubmitGuardResult(
      allowed: true,
      unanswered: unanswered,
      pending: pendingCount,
    );
  }
}
