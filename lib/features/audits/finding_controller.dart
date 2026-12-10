import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/audit_execution.dart';
import '../../data/models/finding.dart';
import '../sync/sync_controller.dart';

class FindingState {
  const FindingState({this.saving = false, this.error});

  final bool saving;
  final AppFailure? error;
}

class FindingController extends Notifier<FindingState> {
  FindingController(this.key);

  final ({String executionId, String itemId}) key;

  @override
  FindingState build() => const FindingState();

  Future<bool> submit(FindingDraft draft) async {
    final queue = ref.read(outboxQueueProvider);
    if (queue == null) {
      return false;
    }
    state = const FindingState(saving: true);
    try {
      await queue.enqueueFinding(key.executionId, key.itemId, draft.toJson());
      await ref.read(syncControllerProvider.notifier).syncNow();
      state = const FindingState();
      return true;
    } on AppFailure catch (failure) {
      state = FindingState(error: failure);
      return false;
    } catch (_) {
      state = const FindingState(error: AppFailure(message: 'Gagal membuat temuan.'));
      return false;
    }
  }
}

bool canRaiseFinding({
  required AuditExecutionItem item,
  required bool hasPendingRespond,
}) {
  return item.response?.response == 'non_comply' &&
      item.finding == null &&
      !hasPendingRespond;
}

final findingControllerProvider =
    NotifierProvider.family<FindingController, FindingState, ({String executionId, String itemId})>(
      FindingController.new,
    );
