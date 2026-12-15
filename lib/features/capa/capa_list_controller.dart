import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/capa_detail.dart';
import '../../data/models/capa_summary.dart';

class CapaListState {
  const CapaListState({
    required this.items,
    required this.total,
    required this.page,
    this.sourceModule,
    this.refreshError,
  });

  final List<CapaSummary> items;
  final int total;
  final int page;
  final String? sourceModule;
  final AppFailure? refreshError;

  bool get hasMore => items.length < total;

  CapaListState copyWith({
    List<CapaSummary>? items,
    int? total,
    int? page,
    String? sourceModule,
    bool clearSource = false,
    AppFailure? refreshError,
    bool clearError = false,
  }) {
    return CapaListState(
      items: items ?? this.items,
      total: total ?? this.total,
      page: page ?? this.page,
      sourceModule: clearSource ? null : (sourceModule ?? this.sourceModule),
      refreshError: clearError ? null : (refreshError ?? this.refreshError),
    );
  }
}

class CapaListController extends AsyncNotifier<CapaListState> {
  bool _loadingMore = false;
  String? _source;
  int _requestId = 0;

  @override
  Future<CapaListState> build() async {
    final repository = ref.watch(capaRepositoryProvider);
    if (repository == null) {
      return const CapaListState(items: [], total: 0, page: 1);
    }
    final source = _source;
    if (source == null) {
      final cached = await repository.cachedList();
      if (cached != null) {
        return CapaListState(
          items: cached.items,
          total: cached.total,
          page: cached.page,
        );
      }
    }
    final page = await repository.fetchFirstPage(
      sourceModule: source,
      cache: source == null,
    );
    return CapaListState(
      items: page.items,
      total: page.total,
      page: page.page,
      sourceModule: source,
    );
  }

  Future<void> setSource(String? source) async {
    if (_source == source &&
        state.value != null &&
        state.value?.sourceModule == source) {
      return;
    }
    _source = source;
    final requestId = ++_requestId;
    if (state.value == null) {
      ref.invalidateSelf();
      return;
    }
    await _fetchFirst(source, requestId: requestId);
  }

  Future<void> refresh({bool silent = false}) async {
    final requestId = ++_requestId;
    await _fetchFirst(_source, requestId: requestId, silent: silent);
  }

  Future<void> _fetchFirst(
    String? source, {
    required int requestId,
    bool silent = false,
  }) async {
    final repository = ref.read(capaRepositoryProvider);
    if (repository == null) {
      return;
    }
    try {
      final page = await repository.fetchFirstPage(
        sourceModule: source,
        cache: source == null,
      );
      if (requestId != _requestId) {
        return;
      }
      state = AsyncData(
        CapaListState(
          items: page.items,
          total: page.total,
          page: page.page,
          sourceModule: source,
        ),
      );
    } on AppFailure catch (failure) {
      if (requestId != _requestId) {
        return;
      }
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(refreshError: failure));
      } else if (!silent) {
        state = AsyncError(failure, StackTrace.current);
      }
    } catch (error, stack) {
      if (requestId != _requestId) {
        return;
      }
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
    if (current == null ||
        repository == null ||
        !current.hasMore ||
        current.sourceModule != _source) {
      return;
    }
    _loadingMore = true;
    final requestId = _requestId;
    final source = current.sourceModule;
    try {
      final page = await repository.fetchNextPage(
        current.page + 1,
        sourceModule: source,
        cache: source == null,
      );
      if (requestId != _requestId || state.value?.sourceModule != source) {
        return;
      }
      final seen = <String>{};
      final items = [...current.items, ...page.items]
          .where((capa) => seen.add(capa.id))
          .toList(growable: false);
      state = AsyncData(
        CapaListState(
          items: items,
          total: page.total,
          page: page.page,
          sourceModule: source,
        ),
      );
    } on AppFailure catch (failure) {
      if (requestId == _requestId) {
        final latest = state.value ?? current;
        state = AsyncData(latest.copyWith(refreshError: failure));
      }
    } finally {
      _loadingMore = false;
    }
  }
}

const _verificationStatuses = {'submitted_for_verification', 'verification'};
const _doneStatuses = {'closed', 'cancelled'};

List<CapaSummary> filterCapaActive(List<CapaSummary> items) => items
    .where((capa) => capaEditableStatuses.contains(capa.status))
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
