import '../../core/http/app_failure.dart';
import '../api/p3_record_api.dart';
import '../models/p3_records.dart';

class P3RecordRepository {
  P3RecordRepository(this._api);

  final P3RecordApi _api;

  Future<List<CoachingRecord>> coachingAll() async {
    final items = <CoachingRecord>[];
    var page = 1;
    while (page <= 20) {
      final result = await mapDioFailure(
        () => _api.coaching(page: page, pageSize: 50),
      );
      items.addAll(result.items);
      if (items.length >= result.total || result.items.isEmpty) {
        break;
      }
      page += 1;
    }
    return List.unmodifiable(items);
  }

  Future<CoachingRecord> coachingDetail(String id) =>
      mapDioFailure(() => _api.coachingDetail(id));

  Future<void> createCoaching(Map<String, dynamic> payload) =>
      mapDioFailure(() => _api.createCoaching(payload));

  Future<void> updateCoaching(String id, Map<String, dynamic> payload) =>
      mapDioFailure(() => _api.updateCoaching(id, payload));

  Future<void> completeFollowup(String followupId) =>
      mapDioFailure(() => _api.completeFollowup(followupId));

  Future<void> createRecurrence(Map<String, dynamic> payload) =>
      mapDioFailure(() => _api.createRecurrence(payload));

  Future<void> updateRecurrence(String id, Map<String, dynamic> payload) =>
      mapDioFailure(() => _api.updateRecurrence(id, payload));

  Future<void> deleteRecurrence(String id) =>
      mapDioFailure(() => _api.deleteRecurrence(id));

  Future<({int generated, int skipped})> generateSchedule(
    String scheduleId,
    String untilIsoDate,
  ) => mapDioFailure(
    () => _api.generateSchedule(scheduleId, untilIsoDate),
  );
}
