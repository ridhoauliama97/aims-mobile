import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/p3_schedule.dart';
import '../home/module_access.dart';
import '../session/session_controller.dart';

class P3ListState {
  const P3ListState({
    required this.schedules,
    required this.total,
    required this.page,
    this.refreshError,
  });

  final List<P3ScheduleSummary> schedules;
  final int total;
  final int page;
  final AppFailure? refreshError;

  bool get hasMore => schedules.length < total;

  P3ListState copyWith({
    List<P3ScheduleSummary>? schedules,
    int? total,
    int? page,
    AppFailure? refreshError,
    bool clearError = false,
  }) {
    return P3ListState(
      schedules: schedules ?? this.schedules,
      total: total ?? this.total,
      page: page ?? this.page,
      refreshError: clearError ? null : (refreshError ?? this.refreshError),
    );
  }
}

class P3ListController extends AsyncNotifier<P3ListState> {
  bool _loadingMore = false;

  @override
  Future<P3ListState> build() async {
    final repository = ref.watch(p3RepositoryProvider);
    final profile = ref.watch(currentUserProfileProvider);
    if (repository == null || profile == null) {
      return const P3ListState(schedules: [], total: 0, page: 1);
    }
    final assessorUserId = p3ShowsAll(profile) ? null : profile.id;
    final cached = await repository.cachedSchedules();
    if (cached != null) {
      return P3ListState(
        schedules: cached.items,
        total: cached.total,
        page: cached.page,
      );
    }
    final page = await repository.fetchFirstPage(assessorUserId);
    return P3ListState(
      schedules: page.items,
      total: page.total,
      page: page.page,
    );
  }

  Future<void> refresh({bool silent = false}) async {
    final repository = ref.read(p3RepositoryProvider);
    final profile = ref.read(currentUserProfileProvider);
    if (repository == null || profile == null) {
      return;
    }
    final assessorUserId = p3ShowsAll(profile) ? null : profile.id;
    try {
      final page = await repository.fetchFirstPage(assessorUserId);
      state = AsyncData(
        P3ListState(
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
    final repository = ref.read(p3RepositoryProvider);
    final profile = ref.read(currentUserProfileProvider);
    if (current == null ||
        repository == null ||
        profile == null ||
        !current.hasMore) {
      return;
    }
    final assessorUserId = p3ShowsAll(profile) ? null : profile.id;
    _loadingMore = true;
    try {
      final page = await repository.fetchNextPage(assessorUserId, current.page + 1);
      final seen = <String>{};
      final schedules = [...current.schedules, ...page.items]
          .where((schedule) => seen.add(schedule.id))
          .toList(growable: false);
      state = AsyncData(
        P3ListState(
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
const _runningStatuses = {'in_progress', 'submitted', 'verification'};
const _doneStatuses = {'completed'};

List<P3ScheduleSummary> filterP3Upcoming(
  List<P3ScheduleSummary> schedules,
) => schedules
    .where((schedule) => _upcomingStatuses.contains(schedule.status))
    .toList(growable: false);

List<P3ScheduleSummary> filterP3Running(List<P3ScheduleSummary> schedules) =>
    schedules
        .where((schedule) => _runningStatuses.contains(schedule.status))
        .toList(growable: false);

List<P3ScheduleSummary> filterP3Done(List<P3ScheduleSummary> schedules) =>
    schedules
        .where((schedule) => _doneStatuses.contains(schedule.status))
        .toList(growable: false);

final p3ListControllerProvider =
    AsyncNotifierProvider<P3ListController, P3ListState>(
      P3ListController.new,
    );
