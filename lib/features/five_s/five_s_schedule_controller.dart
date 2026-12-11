import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/five_s_schedule.dart';
import 'five_s_list_controller.dart';

class FiveSScheduleState {
  const FiveSScheduleState({
    required this.schedule,
    this.starting = false,
    this.startError,
    this.refreshError,
  });

  final FiveSScheduleDetail schedule;
  final bool starting;
  final AppFailure? startError;
  final AppFailure? refreshError;

  bool get canStart => schedule.canStart;

  FiveSScheduleState copyWith({
    FiveSScheduleDetail? schedule,
    bool? starting,
    AppFailure? startError,
    AppFailure? refreshError,
    bool clearStartError = false,
    bool clearRefreshError = false,
  }) {
    return FiveSScheduleState(
      schedule: schedule ?? this.schedule,
      starting: starting ?? this.starting,
      startError: clearStartError ? null : (startError ?? this.startError),
      refreshError: clearRefreshError
          ? null
          : (refreshError ?? this.refreshError),
    );
  }
}

class FiveSScheduleController extends AsyncNotifier<FiveSScheduleState> {
  FiveSScheduleController(this.scheduleId);

  final String scheduleId;

  @override
  Future<FiveSScheduleState> build() async {
    final repository = ref.watch(fiveSRepositoryProvider);
    if (repository == null) {
      throw StateError('Pengguna belum masuk.');
    }
    final cached = await repository.cachedSchedule(scheduleId);
    if (cached != null) {
      return FiveSScheduleState(schedule: cached);
    }
    return FiveSScheduleState(schedule: await repository.refreshSchedule(scheduleId));
  }

  Future<void> refresh() async {
    final repository = ref.read(fiveSRepositoryProvider);
    if (repository == null) {
      return;
    }
    try {
      final schedule = await repository.refreshSchedule(scheduleId);
      state = AsyncData(FiveSScheduleState(schedule: schedule));
    } on AppFailure catch (failure) {
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(refreshError: failure));
      }
    } catch (_) {
      // Keep the cached schedule when a local write fails.
    }
  }

  Future<String?> start() async {
    final current = state.value;
    final repository = ref.read(fiveSRepositoryProvider);
    if (current == null || repository == null || !current.canStart) {
      return null;
    }
    state = AsyncData(current.copyWith(starting: true, clearStartError: true));
    try {
      await repository.start(scheduleId);
      final fresh = await repository.refreshSchedule(scheduleId);
      state = AsyncData(FiveSScheduleState(schedule: fresh));
      ref.invalidate(fiveSListControllerProvider);
      return fresh.assessment?.id;
    } on AppFailure catch (failure) {
      state = AsyncData(current.copyWith(starting: false, startError: failure));
      return null;
    }
  }
}

final fiveSScheduleControllerProvider =
    AsyncNotifierProvider.family<
      FiveSScheduleController,
      FiveSScheduleState,
      String
    >(FiveSScheduleController.new);
