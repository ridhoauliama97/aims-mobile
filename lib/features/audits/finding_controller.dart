import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/audit_execution.dart';
import '../../data/models/finding.dart';
import 'checklist_controller.dart';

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
    final connectivity = ref.read(connectivityMonitorProvider);
    if (!await connectivity.isOnline()) {
      state = const FindingState(
        error: AppFailure(message: 'Temuan harus dibuat saat online.'),
      );
      return false;
    }
    final api = ref.read(auditExecutionApiProvider);
    final cache = ref.read(auditCacheProvider);
    state = const FindingState(saving: true);
    try {
      final finding = await mapDioFailure(() => api.raiseFinding(key.itemId, draft));
      if (cache != null) {
        final execution = await cache.loadExecution(key.executionId);
        if (execution != null) {
          await cache.saveExecution(
            execution.withFinding(
              key.itemId,
              AuditFindingRef(
                id: finding.id,
                findingNo: finding.findingNo,
                status: finding.status,
                title: finding.title,
              ),
            ),
          );
        }
      }
      ref.invalidate(checklistControllerProvider(key.executionId));
      state = const FindingState();
      return true;
    } on AppFailure catch (failure) {
      if (failure.statusCode == 409 &&
          failure.message.toLowerCase().contains('already has a finding')) {
        try {
          final execution = await mapDioFailure(
            () => api.execution(key.executionId),
          );
          final match = execution.items.firstWhere(
            (item) => item.id == key.itemId,
          );
          if (match.finding != null) {
            await cache?.saveExecution(execution);
            ref.invalidate(checklistControllerProvider(key.executionId));
            state = const FindingState();
            return true;
          }
        } catch (_) {
          // Fall through to the server error below.
        }
      }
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
