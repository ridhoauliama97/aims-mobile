import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/attachment.dart';
import '../models/p3_assessment.dart';
import '../models/p3_item.dart';
import '../models/p3_schedule.dart';
import '../models/page_result.dart';

abstract interface class P3Api {
  Future<PageResult<P3ScheduleSummary>> listSchedules({
    String? assessorUserId,
    int page = 1,
    int pageSize = 50,
    String? status,
  });

  Future<P3ScheduleSummary> createSchedule(P3ScheduleDraft draft);

  Future<P3ScheduleDetail> detail(String scheduleId);

  Future<LeaderStandardWorkRef> leaderStandardWork(String id);

  Future<void> schedule(String scheduleId);

  Future<void> start(String scheduleId);

  Future<void> submit(String scheduleId);

  Future<void> beginVerification(String scheduleId);

  Future<void> verify(
    String scheduleId, {
    required String verificationSummary,
    required String effectivenessResult,
  });

  Future<void> reject(String scheduleId, {required String comment});

  Future<P3Assessment> assessment(String assessmentId);

  Future<P3Item> updateItem(String itemId, Map<String, dynamic> payload);

  Future<Map<String, String>> employees();
}

class HttpP3Api implements P3Api {
  HttpP3Api(this._dio);

  final Dio _dio;

  @override
  Future<PageResult<P3ScheduleSummary>> listSchedules({
    String? assessorUserId,
    int page = 1,
    int pageSize = 50,
    String? status,
  }) async {
    final query = <String, dynamic>{
      'assessor_user_id': ?assessorUserId,
      'page': page,
      'page_size': pageSize,
    };
    if (status != null) {
      query['status'] = status;
    }
    final response = await _dio.get<Map<String, dynamic>>(
      '/p3-schedules',
      queryParameters: query,
    );
    final data = response.data!;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => P3ScheduleSummary.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
    return PageResult(
      items: items,
      page: data['page'] as int? ?? page,
      pageSize: data['page_size'] as int? ?? pageSize,
      total: data['total'] as int? ?? items.length,
    );
  }

  @override
  Future<P3ScheduleSummary> createSchedule(P3ScheduleDraft draft) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/p3-schedules',
      data: draft.toJson(),
    );
    return P3ScheduleSummary.fromJson(response.data!);
  }

  @override
  Future<P3ScheduleDetail> detail(String scheduleId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/p3-schedules/$scheduleId',
    );
    return P3ScheduleDetail.fromJson(response.data!);
  }

  @override
  Future<LeaderStandardWorkRef> leaderStandardWork(String id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/leader-standard-work/$id',
    );
    return LeaderStandardWorkRef.fromJson(response.data!);
  }

  @override
  Future<void> schedule(String scheduleId) =>
      _transition(scheduleId, 'schedule');

  @override
  Future<void> start(String scheduleId) => _transition(scheduleId, 'start');

  @override
  Future<void> submit(String scheduleId) => _transition(scheduleId, 'submit');

  @override
  Future<void> beginVerification(String scheduleId) =>
      _transition(scheduleId, 'begin_verification');

  @override
  Future<void> verify(
    String scheduleId, {
    required String verificationSummary,
    required String effectivenessResult,
  }) => _transition(
    scheduleId,
    'verify',
    body: {
      'verification_summary': verificationSummary,
      'effectiveness_result': effectivenessResult,
    },
  );

  @override
  Future<void> reject(String scheduleId, {required String comment}) =>
      _transition(scheduleId, 'reject', body: {'comment': comment});

  Future<void> _transition(
    String scheduleId,
    String action, {
    Map<String, dynamic> body = const {},
  }) async {
    await _dio.post<void>(
      '/p3-schedules/$scheduleId/transitions/$action',
      data: body,
    );
  }

  @override
  Future<P3Assessment> assessment(String assessmentId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/p3-assessments/$assessmentId',
    );
    return P3Assessment.fromJson(response.data!);
  }

  @override
  Future<P3Item> updateItem(
    String itemId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/p3-assessment-items/$itemId',
      data: payload,
    );
    return P3Item.fromJson(response.data!);
  }

  @override
  Future<Map<String, String>> employees() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/employees',
      queryParameters: {'page_size': 500},
    );
    return {
      for (final row in (response.data!['items'] as List? ?? const [])
          .whereType<Map>())
        row['id'] as String: row['full_name'] as String? ?? '',
    };
  }
}

abstract interface class P3EvidenceApi {
  Future<Attachment> upload(
    String itemId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
    required String role,
  });

  Future<List<Attachment>> list(String itemId);

  Future<Uint8List> download(String attachmentId);
}

class HttpP3EvidenceApi implements P3EvidenceApi {
  HttpP3EvidenceApi(this._dio);

  final Dio _dio;

  @override
  Future<Attachment> upload(
    String itemId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
    required String role,
  }) async {
    final length = await file.length();
    final response = await _dio.post<Map<String, dynamic>>(
      '/p3-assessment-items/$itemId/evidence',
      queryParameters: {'evidence_role': role},
      data: file.openRead(),
      options: Options(
        headers: {
          Headers.contentLengthHeader: length,
          Headers.contentTypeHeader: contentType,
          'x-file-name': fileName,
          'idempotency-key': idempotencyKey,
        },
      ),
    );
    return Attachment.fromJson(response.data!);
  }

  @override
  Future<List<Attachment>> list(String itemId) async {
    final response = await _dio.get<List<dynamic>>(
      '/p3-assessment-items/$itemId/evidence',
    );
    return (response.data ?? const [])
        .whereType<Map>()
        .map((row) => Attachment.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<Uint8List> download(String attachmentId) async {
    final response = await _dio.get<List<int>>(
      '/attachments/$attachmentId/download',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const []);
  }
}
