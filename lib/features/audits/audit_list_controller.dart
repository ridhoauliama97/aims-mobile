import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/audit_plan.dart';
import '../home/module_access.dart';
import '../session/session_controller.dart';

class AuditListState {
  const AuditListState({
    required this.plans,
    required this.total,
    required this.page,
    this.refreshError,
  });

  final List<AuditPlanSummary> plans;
  final int total;
  final int page;
  final AppFailure? refreshError;

  bool get hasMore => plans.length < total;

  AuditListState copyWith({
    List<AuditPlanSummary>? plans,
    int? total,
    int? page,
    AppFailure? refreshError,
    bool clearError = false,
  }) {
    return AuditListState(
      plans: plans ?? this.plans,
      total: total ?? this.total,
      page: page ?? this.page,
      refreshError: clearError ? null : (refreshError ?? this.refreshError),
    );
  }
}

class AuditListController extends AsyncNotifier<AuditListState> {
  bool _loadingMore = false;

  @override
  Future<AuditListState> build() async {
    final repository = ref.watch(auditPlanRepositoryProvider);
    final profile = ref.watch(currentUserProfileProvider);
    if (repository == null) {
      return const AuditListState(plans: [], total: 0, page: 1);
    }
    final mine = profile == null || !auditShowsAll(profile);
    final cached = await repository.cachedPlans();
    if (cached != null) {
      return AuditListState(plans: cached.items, total: cached.total, page: cached.page);
    }
    final page = await repository.fetchFirstPage(mine: mine);
    return AuditListState(plans: page.items, total: page.total, page: page.page);
  }

  Future<void> refresh({bool silent = false}) async {
    final repository = ref.read(auditPlanRepositoryProvider);
    if (repository == null) {
      return;
    }
    try {
      final profile = ref.read(currentUserProfileProvider);
      final mine = profile == null || !auditShowsAll(profile);
      final page = await repository.fetchFirstPage(mine: mine);
      state = AsyncData(
        AuditListState(plans: page.items, total: page.total, page: page.page),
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
    final repository = ref.read(auditPlanRepositoryProvider);
    if (current == null || repository == null || !current.hasMore) {
      return;
    }
    _loadingMore = true;
    try {
      final profile = ref.read(currentUserProfileProvider);
      final mine = profile == null || !auditShowsAll(profile);
      final page = await repository.fetchNextPage(current.page + 1, mine: mine);
      final seen = <String>{};
      final plans = [...current.plans, ...page.items]
          .where((plan) => seen.add(plan.id))
          .toList(growable: false);
      state = AsyncData(AuditListState(plans: plans, total: page.total, page: page.page));
    } on AppFailure catch (failure) {
      state = AsyncData(current.copyWith(refreshError: failure));
    } finally {
      _loadingMore = false;
    }
  }
}

const _upcomingStatuses = {'draft', 'planned', 'scheduled', 'rescheduled'};
const _runningStatuses = {'in_progress', 'submitted', 'verification'};
const _doneStatuses = {'completed', 'closed'};

List<AuditPlanSummary> filterUpcoming(List<AuditPlanSummary> plans) =>
    plans.where((plan) => _upcomingStatuses.contains(plan.status)).toList(growable: false);

List<AuditPlanSummary> filterRunning(List<AuditPlanSummary> plans) =>
    plans.where((plan) => _runningStatuses.contains(plan.status)).toList(growable: false);

List<AuditPlanSummary> filterDone(List<AuditPlanSummary> plans) =>
    plans.where((plan) => _doneStatuses.contains(plan.status)).toList(growable: false);

final auditListControllerProvider =
    AsyncNotifierProvider<AuditListController, AuditListState>(AuditListController.new);
