import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/five_s_schedule.dart';
import '../home/module_access.dart';
import '../session/session_controller.dart';

class FiveSListState {
  const FiveSListState({
    required this.schedules,
    required this.total,
    required this.page,
    this.refreshError,
  });

  final List<FiveSScheduleSummary> schedules;
  final int total;
  final int page;
  final AppFailure? refreshError;

  bool get hasMore => schedules.length < total;

  FiveSListState copyWith({
    List<FiveSScheduleSummary>? schedules,
    int? total,
    int? page,
    AppFailure? refreshError,
    bool clearError = false,
  }) {
    return FiveSListState(
      schedules: schedules ?? this.schedules,
      total: total ?? this.total,
      page: page ?? this.page,
      refreshError: clearError ? null : (refreshError ?? this.refreshError),
    );
  }
}

class FiveSListController extends AsyncNotifier<FiveSListState> {
  bool _loadingMore = false;

  @override
  Future<FiveSListState> build() async {
    final repository = ref.watch(fiveSRepositoryProvider);
    final profile = ref.watch(currentUserProfileProvider);
    if (repository == null || profile == null) {
      return const FiveSListState(schedules: [], total: 0, page: 1);
    }
    final assessorUserId = fiveSShowsAll(profile) ? null : profile.id;
    final cached = await repository.cachedSchedules();
    if (cached != null) {
      return FiveSListState(
        schedules: cached.items,
        total: cached.total,
        page: cached.page,
      );
    }
    final page = await repository.fetchFirstPage(assessorUserId);
    return FiveSListState(
      schedules: page.items,
      total: page.total,
      page: page.page,
    );
  }

  Future<void> refresh({bool silent = false}) async {
    final repository = ref.read(fiveSRepositoryProvider);
    final profile = ref.read(currentUserProfileProvider);
    if (repository == null || profile == null) {
      return;
    }
    final assessorUserId = fiveSShowsAll(profile) ? null : profile.id;
    try {
      final page = await repository.fetchFirstPage(assessorUserId);
      state = AsyncData(
        FiveSListState(
          schedules: page.items,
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
    final repository = ref.read(fiveSRepositoryProvider);
    final profile = ref.read(currentUserProfileProvider);
    if (current == null || repository == null || profile == null || !current.hasMore) {
      return;
    }
    final assessorUserId = fiveSShowsAll(profile) ? null : profile.id;
    _loadingMore = true;
    try {
      final page = await repository.fetchNextPage(assessorUserId, current.page + 1);
      final seen = <String>{};
      final schedules = [...current.schedules, ...page.items]
          .where((schedule) => seen.add(schedule.id))
          .toList(growable: false);
      state = AsyncData(
        FiveSListState(
          schedules: schedules,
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

const _upcomingStatuses = {'planned', 'scheduled'};
const _runningStatuses = {'in_progress', 'assessment', 'score_calculation'};
const _doneStatuses = {'completed', 'gap_evaluated'};

List<FiveSScheduleSummary> filterFiveSUpcoming(
  List<FiveSScheduleSummary> schedules,
) => schedules
    .where((schedule) => _upcomingStatuses.contains(schedule.status))
    .toList(growable: false);

List<FiveSScheduleSummary> filterFiveSRunning(
  List<FiveSScheduleSummary> schedules,
) => schedules
    .where((schedule) => _runningStatuses.contains(schedule.status))
    .toList(growable: false);

List<FiveSScheduleSummary> filterFiveSDone(
  List<FiveSScheduleSummary> schedules,
) => schedules
    .where((schedule) => _doneStatuses.contains(schedule.status))
    .toList(growable: false);

final fiveSListControllerProvider =
    AsyncNotifierProvider<FiveSListController, FiveSListState>(
      FiveSListController.new,
    );
