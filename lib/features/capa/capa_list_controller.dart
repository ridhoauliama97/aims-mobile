import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/capa_summary.dart';

class CapaListState {
  const CapaListState({
    required this.items,
    required this.total,
    required this.page,
    this.refreshError,
  });

  final List<CapaSummary> items;
  final int total;
  final int page;
  final AppFailure? refreshError;

  bool get hasMore => items.length < total;

  CapaListState copyWith({
    List<CapaSummary>? items,
    int? total,
    int? page,
    AppFailure? refreshError,
    bool clearError = false,
  }) {
    return CapaListState(
      items: items ?? this.items,
      total: total ?? this.total,
      page: page ?? this.page,
      refreshError: clearError ? null : (refreshError ?? this.refreshError),
    );
  }
}

class CapaListController extends AsyncNotifier<CapaListState> {
  bool _loadingMore = false;

  @override
  Future<CapaListState> build() async {
    final repository = ref.watch(capaRepositoryProvider);
    if (repository == null) {
      return const CapaListState(items: [], total: 0, page: 1);
    }
    final cached = await repository.cachedList();
    if (cached != null) {
      return CapaListState(
        items: cached.items,
        total: cached.total,
        page: cached.page,
      );
    }
    final page = await repository.fetchFirstPage();
    return CapaListState(
      items: page.items,
      total: page.total,
      page: page.page,
    );
  }

  Future<void> refresh({bool silent = false}) async {
    final repository = ref.read(capaRepositoryProvider);
    if (repository == null) {
      return;
    }
    try {
      final page = await repository.fetchFirstPage();
      state = AsyncData(
        CapaListState(
          items: page.items,
          total: page.total,
          page: page.page,
        ),
      );
    } on AppFailure catch (failure) {
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(refreshError: failure));
      } else if (!silent) {
        state = AsyncError(failure, StackTrace.current);
      }
    } catch (error, stack) {
      if (!silent) {
        state = AsyncError(error, stack);
      }
    }
  }

  Future<void> loadMore() async {
    if (_loadingMore) {
      return;
    }
    final current = state.value;
    final repository = ref.read(capaRepositoryProvider);
    if (current == null || repository == null || !current.hasMore) {
      return;
    }
    _loadingMore = true;
    try {
      final page = await repository.fetchNextPage(current.page + 1);
      final seen = <String>{};
      final items = [...current.items, ...page.items]
          .where((capa) => seen.add(capa.id))
          .toList(growable: false);
      state = AsyncData(
        CapaListState(
          items: items,
          total: page.total,
          page: page.page,
        ),
      );
    } on AppFailure catch (failure) {
      state = AsyncData(current.copyWith(refreshError: failure));
    } finally {
      _loadingMore = false;
    }
  }
}

const _activeStatuses = {
  'open',
  'root_cause_analysis',
  'action_planned',
  'implementation',
  'rejected',
};
const _verificationStatuses = {'submitted_for_verification', 'verification'};
const _doneStatuses = {'closed', 'cancelled'};

List<CapaSummary> filterCapaActive(List<CapaSummary> items) => items
    .where((capa) => _activeStatuses.contains(capa.status))
    .toList(growable: false);

List<CapaSummary> filterCapaVerification(List<CapaSummary> items) => items
    .where((capa) => _verificationStatuses.contains(capa.status))
    .toList(growable: false);

List<CapaSummary> filterCapaDone(List<CapaSummary> items) => items
    .where((capa) => _doneStatuses.contains(capa.status))
    .toList(growable: false);

final capaListControllerProvider =
    AsyncNotifierProvider<CapaListController, CapaListState>(
      CapaListController.new,
    );
