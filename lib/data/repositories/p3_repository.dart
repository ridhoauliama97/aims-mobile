import '../../core/http/app_failure.dart';
import '../api/p3_api.dart';
import '../cache/p3_cache.dart';
import '../models/p3_assessment.dart';
import '../models/p3_item.dart';
import '../models/p3_schedule.dart';
import '../models/page_result.dart';
import '../models/schedule_create_failure.dart';

class P3Repository {
  P3Repository(this._api, this._cache);

  final P3Api _api;
  final P3Cache _cache;

  Future<PageResult<P3ScheduleSummary>?> cachedSchedules() =>
      _cache.loadSchedules();

  Future<PageResult<P3ScheduleSummary>> fetchFirstPage(
    String? assessorUserId,
  ) async {
    final page = await mapDioFailure(
      () => _api.listSchedules(assessorUserId: assessorUserId),
    );
    await _cache.saveSchedules(page, append: false);
    return page;
  }

  Future<PageResult<P3ScheduleSummary>> fetchNextPage(
    String? assessorUserId,
    int page,
  ) async {
    final result = await mapDioFailure(
      () => _api.listSchedules(assessorUserId: assessorUserId, page: page),
    );
    await _cache.saveSchedules(result, append: true);
    return result;
  }

  Future<P3ScheduleSummary> createSchedule(P3ScheduleDraft draft) async {
    final summary = await mapDioFailure(() => _api.createSchedule(draft));
    try {
      await schedule(summary.id);
    } catch (error) {
      throw ScheduleCreateFailure(scheduleId: summary.id, cause: error);
    }
    return summary;
  }

  Future<void> schedule(String id) => mapDioFailure(() => _api.schedule(id));

  Future<LeaderStandardWorkRef> leaderStandardWork(String id) =>
      mapDioFailure(() => _api.leaderStandardWork(id));

  Future<P3ScheduleDetail?> cachedSchedule(String id) =>
      _cache.loadSchedule(id);

  Future<P3ScheduleDetail> refreshSchedule(String id) async {
    final schedule = await mapDioFailure(() => _api.detail(id));
    await _cache.saveSchedule(schedule);
    return schedule;
  }

  Future<P3Assessment?> cachedAssessment(String id) =>
      _cache.loadAssessment(id);

  Future<P3Assessment> refreshAssessment(String id) async {
    final assessment = await mapDioFailure(() => _api.assessment(id));
    await _cache.saveAssessment(assessment);
    return assessment;
  }

  Future<void> cacheAssessment(P3Assessment assessment) =>
      _cache.saveAssessment(assessment);

  Future<P3Assessment> updateLocalItem(
    String assessmentId,
    String itemId,
    P3ItemUpdate update,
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

  Future<void> submit(String scheduleId) =>
      mapDioFailure(() => _api.submit(scheduleId));

  Future<void> beginVerification(String scheduleId) =>
      mapDioFailure(() => _api.beginVerification(scheduleId));

  Future<void> verify(
    String scheduleId, {
    required String verificationSummary,
    required String effectivenessResult,
  }) => mapDioFailure(
    () => _api.verify(
      scheduleId,
      verificationSummary: verificationSummary,
      effectivenessResult: effectivenessResult,
    ),
  );

  Future<void> reject(String scheduleId, {required String comment}) =>
      mapDioFailure(() => _api.reject(scheduleId, comment: comment));

  Future<Map<String, String>> employees() async {
    final cached = await _cache.loadEmployees();
    if (cached != null) {
      return cached;
    }
    final employees = await mapDioFailure(() => _api.employees());
    await _cache.saveEmployees(employees);
    return employees;
  }
}
