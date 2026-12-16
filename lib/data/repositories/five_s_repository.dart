import '../../core/http/app_failure.dart';
import '../api/five_s_api.dart';
import '../cache/five_s_cache.dart';
import '../models/five_s_assessment.dart';
import '../models/five_s_item.dart';
import '../models/five_s_schedule.dart';
import '../models/page_result.dart';
import '../models/schedule_create_failure.dart';

class FiveSRepository {
  FiveSRepository(this._api, this._cache);

  final FiveSApi _api;
  final FiveSCache _cache;

  Future<PageResult<FiveSScheduleSummary>?> cachedSchedules() =>
      _cache.loadSchedules();

  Future<PageResult<FiveSScheduleSummary>> fetchFirstPage(
    String? assessorUserId,
  ) async {
    final page = await mapDioFailure(
      () => _api.listSchedules(assessorUserId: assessorUserId),
    );
    await _cache.saveSchedules(page, append: false);
    return page;
  }

  Future<PageResult<FiveSScheduleSummary>> fetchNextPage(
    String? assessorUserId,
    int page,
  ) async {
    final result = await mapDioFailure(
      () => _api.listSchedules(assessorUserId: assessorUserId, page: page),
    );
    await _cache.saveSchedules(result, append: true);
    return result;
  }

  Future<FiveSScheduleDetail?> cachedSchedule(String id) =>
      _cache.loadSchedule(id);

  Future<FiveSScheduleSummary> createSchedule(FiveSScheduleDraft draft) async {
    final summary = await mapDioFailure(() => _api.createSchedule(draft));
    try {
      await schedule(summary.id);
    } catch (error) {
      throw ScheduleCreateFailure(scheduleId: summary.id, cause: error);
    }
    return summary;
  }

  Future<void> schedule(String scheduleId) =>
      mapDioFailure(() => _api.schedule(scheduleId));

  Future<FiveSScheduleDetail> refreshSchedule(String id) async {
    final schedule = await mapDioFailure(() => _api.detail(id));
    await _cache.saveSchedule(schedule);
    return schedule;
  }

  Future<FiveSAssessment?> cachedAssessment(String id) =>
      _cache.loadAssessment(id);

  Future<FiveSAssessment> refreshAssessment(String id) async {
    final assessment = await mapDioFailure(() => _api.assessment(id));
    await _cache.saveAssessment(assessment);
    return assessment;
  }

  Future<FiveSAssessment> updateLocalItem(
    String assessmentId,
    String itemId,
    FiveSItemUpdate update,
  ) async {
    final current = await _cache.loadAssessment(assessmentId);
    if (current == null) {
      throw StateError('Assessment $assessmentId is not cached.');
    }
    final item = current.items.firstWhere((candidate) => candidate.id == itemId);
    final updated = current.withItem(update.applyTo(item));
    await _cache.saveAssessment(updated);
    return updated;
  }

  Future<void> start(String scheduleId) =>
      mapDioFailure(() => _api.start(scheduleId));

  Future<void> assess(String scheduleId) =>
      mapDioFailure(() => _api.assess(scheduleId));

  Future<void> calculate(String scheduleId) =>
      mapDioFailure(() => _api.calculate(scheduleId));

  Future<void> complete(
    String scheduleId, {
    required String verificationSummary,
    required String effectivenessResult,
  }) => mapDioFailure(
    () => _api.complete(
      scheduleId,
      verificationSummary: verificationSummary,
      effectivenessResult: effectivenessResult,
    ),
  );

  Future<void> evaluateGaps(String scheduleId) =>
      mapDioFailure(() => _api.evaluateGaps(scheduleId));

  Future<List<FiveSArea>> areas() async {
    final cached = await _cache.loadAreas();
    if (cached != null) {
      return cached;
    }
    final areas = await mapDioFailure(() => _api.areas());
    await _cache.saveAreas(areas);
    return areas;
  }
}
