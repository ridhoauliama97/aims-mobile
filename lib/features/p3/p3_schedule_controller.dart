import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/p3_schedule.dart';
import 'p3_list_controller.dart';

class P3ScheduleState {
  const P3ScheduleState({
    required this.schedule,
    this.starting = false,
    this.startedUnknown = false,
    this.startError,
    this.transitioning = false,
    this.transitionError,
    this.refreshError,
  });

  final P3ScheduleDetail schedule;
  final bool starting;
  final bool startedUnknown;
  final AppFailure? startError;
  final bool transitioning;
  final AppFailure? transitionError;
  final AppFailure? refreshError;

  bool get canStart => schedule.canStart && !startedUnknown;
  bool get canSchedule => schedule.canSchedule;
  bool get canBeginVerification => schedule.canBeginVerification;
  bool get canVerify => schedule.canVerify;
  bool get canReject => schedule.canReject;

  P3ScheduleState copyWith({
    P3ScheduleDetail? schedule,
    bool? starting,
    bool? startedUnknown,
    AppFailure? startError,
    bool? transitioning,
    AppFailure? transitionError,
    AppFailure? refreshError,
    bool clearStartError = false,
    bool clearTransitionError = false,
    bool clearRefreshError = false,
  }) {
    return P3ScheduleState(
      schedule: schedule ?? this.schedule,
      starting: starting ?? this.starting,
      startedUnknown: startedUnknown ?? this.startedUnknown,
      startError: clearStartError ? null : (startError ?? this.startError),
      transitioning: transitioning ?? this.transitioning,
      transitionError: clearTransitionError
          ? null
          : (transitionError ?? this.transitionError),
      refreshError: clearRefreshError
          ? null
          : (refreshError ?? this.refreshError),
    );
  }
}

class P3ScheduleController extends AsyncNotifier<P3ScheduleState> {
  P3ScheduleController(this.scheduleId);

  final String scheduleId;

  @override
  Future<P3ScheduleState> build() async {
    final repository = ref.watch(p3RepositoryProvider);
    if (repository == null) {
      throw StateError('Pengguna belum masuk.');
    }
    final cached = await repository.cachedSchedule(scheduleId);
    if (cached != null) {
      return P3ScheduleState(schedule: cached);
    }
    return P3ScheduleState(
      schedule: await repository.refreshSchedule(scheduleId),
    );
  }

  Future<void> refresh() async {
    final repository = ref.read(p3RepositoryProvider);
    if (repository == null) {
      return;
    }
    try {
      final schedule = await repository.refreshSchedule(scheduleId);
      state = AsyncData(P3ScheduleState(schedule: schedule));
    } on AppFailure catch (failure) {
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(refreshError: failure));
      }
    } catch (_) {
      // Keep the cached schedule when a local write fails.
    }
  }

  Future<bool> scheduleNow() async {
    final current = state.value;
    final repository = ref.read(p3RepositoryProvider);
    if (current == null || repository == null || !current.canSchedule) {
      return false;
    }
    state = AsyncData(
      current.copyWith(transitioning: true, clearTransitionError: true),
    );
    try {
      await repository.schedule(scheduleId);
      final fresh = await repository.refreshSchedule(scheduleId);
      state = AsyncData(P3ScheduleState(schedule: fresh));
      ref.invalidate(p3ListControllerProvider);
      return true;
    } on AppFailure catch (failure) {
      state = AsyncData(
        current.copyWith(transitioning: false, transitionError: failure),
      );
      return false;
    }
  }

  Future<bool> verify({
    required String verificationSummary,
    required String effectivenessResult,
  }) async {
    final current = state.value;
    final repository = ref.read(p3RepositoryProvider);
    if (current == null ||
        repository == null ||
        (!current.canBeginVerification && !current.canVerify)) {
      return false;
    }
    state = AsyncData(
      current.copyWith(transitioning: true, clearTransitionError: true),
    );
    try {
      if (current.canBeginVerification) {
        await repository.beginVerification(scheduleId);
      }
      await repository.verify(
        scheduleId,
        verificationSummary: verificationSummary,
        effectivenessResult: effectivenessResult,
      );
      final fresh = await repository.refreshSchedule(scheduleId);
      state = AsyncData(P3ScheduleState(schedule: fresh));
      ref.invalidate(p3ListControllerProvider);
      return true;
    } on AppFailure catch (failure) {
      await refresh();
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(transitioning: false, transitionError: failure),
      );
      return false;
    }
  }

  Future<bool> reject({required String comment}) async {
    final current = state.value;
    final repository = ref.read(p3RepositoryProvider);
    if (current == null || repository == null || !current.canReject) {
      return false;
    }
    state = AsyncData(
      current.copyWith(transitioning: true, clearTransitionError: true),
    );
    try {
      await repository.reject(scheduleId, comment: comment);
      final fresh = await repository.refreshSchedule(scheduleId);
      state = AsyncData(P3ScheduleState(schedule: fresh));
      ref.invalidate(p3ListControllerProvider);
      return true;
    } on AppFailure catch (failure) {
      state = AsyncData(
        current.copyWith(transitioning: false, transitionError: failure),
      );
      return false;
    }
  }

  Future<String?> start() async {
    final current = state.value;
    final repository = ref.read(p3RepositoryProvider);
    if (current == null || repository == null || !current.canStart) {
      return null;
    }
    state = AsyncData(current.copyWith(starting: true, clearStartError: true));
    try {
      await repository.start(scheduleId);
    } on AppFailure catch (failure) {
      state = AsyncData(current.copyWith(starting: false, startError: failure));
      return null;
    }
    try {
      final fresh = await repository.refreshSchedule(scheduleId);
      state = AsyncData(P3ScheduleState(schedule: fresh));
      ref.invalidate(p3ListControllerProvider);
      await ref.read(p3ListControllerProvider.notifier).refresh(silent: true);
      return fresh.assessment?.id;
    } on AppFailure {
      state = AsyncData(
        current.copyWith(
          starting: false,
          startedUnknown: true,
          startError: const AppFailure(
            message: 'Penilaian dimulai. Muat ulang detail.',
          ),
        ),
      );
      return null;
    } catch (_) {
      state = AsyncData(
        current.copyWith(
          starting: false,
          startedUnknown: true,
          startError: const AppFailure(
            message: 'Penilaian dimulai. Muat ulang detail.',
          ),
        ),
      );
      return null;
    }
  }
}

final p3ScheduleControllerProvider =
    AsyncNotifierProvider.family<P3ScheduleController, P3ScheduleState, String>(
      P3ScheduleController.new,
    );
