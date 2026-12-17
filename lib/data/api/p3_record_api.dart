import 'package:dio/dio.dart';

import '../models/page_result.dart';
import '../models/p3_records.dart';

abstract interface class P3RecordApi {
  Future<PageResult<CoachingRecord>> coaching({int page = 1, int pageSize = 50});

  Future<CoachingRecord> coachingDetail(String id);

  Future<void> createCoaching(Map<String, dynamic> payload);

  Future<void> updateCoaching(String id, Map<String, dynamic> payload);

  Future<void> completeFollowup(String followupId);

  Future<void> createRecurrence(Map<String, dynamic> payload);

  Future<void> updateRecurrence(String id, Map<String, dynamic> payload);

  Future<void> deleteRecurrence(String id);

  Future<({int generated, int skipped})> generateSchedule(
    String scheduleId,
    String untilIsoDate,
  );
}

class HttpP3RecordApi implements P3RecordApi {
  HttpP3RecordApi(this._dio);

  final Dio _dio;

  @override
  Future<PageResult<CoachingRecord>> coaching({
    int page = 1,
    int pageSize = 50,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/coaching-records',
      queryParameters: {'page': page, 'page_size': pageSize},
    );
    final data = response.data!;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => CoachingRecord.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
    return PageResult(
      items: items,
      page: data['page'] as int? ?? page,
      pageSize: data['page_size'] as int? ?? pageSize,
      total: data['total'] as int? ?? items.length,
    );
  }

  @override
  Future<CoachingRecord> coachingDetail(String id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/coaching-records/$id',
    );
    return CoachingRecord.fromJson(response.data!);
  }

  @override
  Future<void> createCoaching(Map<String, dynamic> payload) async {
    await _dio.post<void>('/coaching-records', data: payload);
  }

  @override
  Future<void> updateCoaching(String id, Map<String, dynamic> payload) async {
    await _dio.patch<void>('/coaching-records/$id', data: payload);
  }

  @override
  Future<void> completeFollowup(String followupId) async {
    await _dio.post<void>('/coaching-followups/$followupId/complete');
  }

  @override
  Future<void> createRecurrence(Map<String, dynamic> payload) async {
    await _dio.post<void>('/p3-schedule-recurrences', data: payload);
  }

  @override
  Future<void> updateRecurrence(String id, Map<String, dynamic> payload) async {
    await _dio.patch<void>('/p3-schedule-recurrences/$id', data: payload);
  }

  @override
  Future<void> deleteRecurrence(String id) async {
    await _dio.delete<void>('/p3-schedule-recurrences/$id');
  }

  @override
  Future<({int generated, int skipped})> generateSchedule(
    String scheduleId,
    String untilIsoDate,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/p3-schedules/$scheduleId/generate',
      data: {'until': untilIsoDate},
    );
    return (
      generated: (response.data?['generated'] as num?)?.toInt() ?? 0,
      skipped: (response.data?['skipped'] as num?)?.toInt() ?? 0,
    );
  }
}
