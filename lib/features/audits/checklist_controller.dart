import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/audit_execution.dart';

class ItemSection {
  const ItemSection({required this.title, required this.items});

  final String? title;
  final List<AuditExecutionItem> items;
}

class ChecklistState {
  const ChecklistState({required this.execution, this.refreshError});

  final AuditExecution execution;
  final AppFailure? refreshError;

  int get answered => execution.items.where((item) => item.response != null).length;

  int get total => execution.items.length;

  double get progress => total == 0 ? 0 : answered / total;

  List<ItemSection> get sections {
    final grouped = <String?, List<AuditExecutionItem>>{};
    for (final item in execution.items) {
      grouped.putIfAbsent(item.sectionTitle, () => []).add(item);
    }
    return grouped.entries
        .map((entry) => ItemSection(title: entry.key, items: entry.value))
        .toList(growable: false);
  }

  ChecklistState copyWith({
    AuditExecution? execution,
    AppFailure? refreshError,
    bool clearError = false,
  }) {
    return ChecklistState(
      execution: execution ?? this.execution,
      refreshError: clearError ? null : (refreshError ?? this.refreshError),
    );
  }
}

class ChecklistController extends AsyncNotifier<ChecklistState> {
  ChecklistController(this.executionId);

  final String executionId;

  @override
  Future<ChecklistState> build() async {
    final repository = ref.watch(auditExecutionRepositoryProvider);
    if (repository == null) {
      throw StateError('Pengguna belum masuk.');
    }
    final cached = await repository.cached(executionId);
    if (cached != null) {
      return ChecklistState(execution: cached);
    }
    return ChecklistState(execution: await repository.refresh(executionId));
  }

  Future<void> refresh() async {
    final repository = ref.read(auditExecutionRepositoryProvider);
    if (repository == null) {
      return;
    }
    try {
      final execution = await repository.refresh(executionId);
      state = AsyncData(ChecklistState(execution: execution));
    } on AppFailure catch (failure) {
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(refreshError: failure));
      }
    } catch (_) {
      // Keep the cached execution when a local write fails.
    }
  }
}

final checklistControllerProvider =
    AsyncNotifierProvider.family<ChecklistController, ChecklistState, String>(
      ChecklistController.new,
    );
