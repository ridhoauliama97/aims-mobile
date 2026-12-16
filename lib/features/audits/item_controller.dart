import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/audit_execution.dart';
import '../sync/sync_controller.dart';
import 'checklist_controller.dart';

class ItemState {
  const ItemState({
    required this.item,
    this.draftRemarks,
    this.editable = false,
    this.saving = false,
    this.error,
  });

  final AuditExecutionItem item;
  final String? draftRemarks;
  final bool editable;
  final bool saving;
  final AppFailure? error;

  ItemState copyWith({
    AuditExecutionItem? item,
    String? draftRemarks,
    bool clearDraft = false,
    bool? editable,
    bool? saving,
    AppFailure? error,
    bool clearError = false,
  }) {
    return ItemState(
      item: item ?? this.item,
      draftRemarks: clearDraft ? null : (draftRemarks ?? this.draftRemarks),
      editable: editable ?? this.editable,
      saving: saving ?? this.saving,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ItemController extends AsyncNotifier<ItemState> {
  ItemController(this.key);

  final ({String executionId, String itemId}) key;

  @override
  Future<ItemState> build() async {
    final repository = ref.watch(auditExecutionRepositoryProvider);
    if (repository == null) {
      throw StateError('Pengguna belum masuk.');
    }
    var execution = await repository.cached(key.executionId);
    execution ??= await repository.refresh(key.executionId);
    final item = execution.items.firstWhere((item) => item.id == key.itemId);
    return ItemState(
      item: item,
      draftRemarks: item.response?.remarks,
      editable: execution.status == 'in_progress',
    );
  }

  Future<void> selectResponse(String value) async {
    final current = state.value;
    final repository = ref.read(auditExecutionRepositoryProvider);
    if (current == null || repository == null) {
      return;
    }
    if (!current.editable) {
      state = AsyncData(
        current.copyWith(
          error: const AppFailure(
            message: 'Audit sudah selesai. Checklist hanya dapat dilihat.',
          ),
        ),
      );
      return;
    }
    final item = current.item;
    if (item.finding != null && value != 'non_comply') {
      state = AsyncData(
        current.copyWith(
          error: const AppFailure(
            message: 'Jawaban tidak bisa diubah karena sudah ada temuan.',
          ),
        ),
      );
      return;
    }

    final response = AuditResponse(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      response: value,
      remarks: current.draftRemarks,
      respondedAt: DateTime.now().toIso8601String(),
    );
    await ref
        .read(outboxQueueProvider)
        ?.enqueueRespond(
          key.executionId,
          key.itemId,
          value,
          current.draftRemarks,
          previousResponse: current.item.response?.toJson(),
        );
    final execution = await repository.updateLocalResponse(
      key.executionId,
      key.itemId,
      response,
    );
    final updatedItem = execution.items.firstWhere((item) => item.id == key.itemId);
    ref.invalidate(checklistControllerProvider(key.executionId));
    state = AsyncData(current.copyWith(item: updatedItem, clearError: true));
    unawaited(ref.read(syncControllerProvider.notifier).syncNow());
  }

  Future<void> saveRemarks(String text) async {
    final current = state.value;
    final repository = ref.read(auditExecutionRepositoryProvider);
    if (current == null || repository == null || !current.editable) {
      return;
    }
    final remarks = text.trim().isEmpty ? null : text.trim();
    final response = current.item.response;
    if (response == null) {
      state = AsyncData(
        current.copyWith(draftRemarks: remarks, clearDraft: remarks == null),
      );
      return;
    }
    final savedRemarks = response.remarks?.trim();
    if ((remarks ?? '') == (savedRemarks ?? '')) {
      if (current.draftRemarks != remarks) {
        state = AsyncData(
          current.copyWith(
            draftRemarks: remarks,
            clearDraft: remarks == null,
            clearError: true,
          ),
        );
      }
      return;
    }

    final updatedResponse = response.copyWith(
      remarks: remarks,
      clearRemarks: remarks == null,
    );
    await ref
        .read(outboxQueueProvider)
        ?.enqueueRespond(
          key.executionId,
          key.itemId,
          response.response,
          remarks,
          previousResponse: response.toJson(),
        );
    final execution = await repository.updateLocalResponse(
      key.executionId,
      key.itemId,
      updatedResponse,
    );
    final updatedItem = execution.items.firstWhere((item) => item.id == key.itemId);
    ref.invalidate(checklistControllerProvider(key.executionId));
    state = AsyncData(
      current.copyWith(
        item: updatedItem,
        draftRemarks: remarks,
        clearDraft: remarks == null,
        clearError: true,
      ),
    );
    unawaited(ref.read(syncControllerProvider.notifier).syncNow());
  }
}

final itemControllerProvider =
    AsyncNotifierProvider.family<ItemController, ItemState, ({String executionId, String itemId})>(
      ItemController.new,
    );
