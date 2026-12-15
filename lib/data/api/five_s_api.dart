import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/attachment.dart';
import '../models/five_s_assessment.dart';
import '../models/five_s_item.dart';
import '../models/five_s_schedule.dart';
import '../models/page_result.dart';

abstract interface class FiveSApi {
  Future<PageResult<FiveSScheduleSummary>> listSchedules({
    String? assessorUserId,
    int page = 1,
    int pageSize = 50,
    String? status,
  });

  Future<FiveSScheduleSummary> createSchedule(FiveSScheduleDraft draft);

  Future<FiveSScheduleDetail> detail(String scheduleId);

  Future<void> schedule(String scheduleId);

  Future<void> start(String scheduleId);

  Future<void> assess(String scheduleId);

  Future<void> calculate(String scheduleId);

  Future<void> complete(
    String scheduleId, {
    required String verificationSummary,
    required String effectivenessResult,
  });

  Future<void> evaluateGaps(String scheduleId);

  Future<FiveSAssessment> assessment(String assessmentId);

  Future<FiveSItem> updateItem(String itemId, Map<String, dynamic> payload);

  Future<List<FiveSArea>> areas();
}

class HttpFiveSApi implements FiveSApi {
  HttpFiveSApi(this._dio);

  final Dio _dio;

  @override
  Future<PageResult<FiveSScheduleSummary>> listSchedules({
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
      '/five-s-schedules',
      queryParameters: query,
    );
    final data = response.data!;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => FiveSScheduleSummary.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
    return PageResult(
      items: items,
      page: data['page'] as int? ?? page,
      pageSize: data['page_size'] as int? ?? pageSize,
      total: data['total'] as int? ?? items.length,
    );
  }

  @override
  Future<FiveSScheduleSummary> createSchedule(FiveSScheduleDraft draft) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/five-s-schedules',
      data: draft.toJson(),
    );
    return FiveSScheduleSummary.fromJson(response.data!);
  }

  @override
  Future<FiveSScheduleDetail> detail(String scheduleId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/five-s-schedules/$scheduleId',
    );
    return FiveSScheduleDetail.fromJson(response.data!);
  }

  @override
  Future<void> schedule(String scheduleId) =>
      _transition(scheduleId, 'schedule');

  @override
  Future<void> start(String scheduleId) =>
      _transition(scheduleId, 'start');

  @override
  Future<void> assess(String scheduleId) =>
      _transition(scheduleId, 'assess');

  @override
  Future<void> calculate(String scheduleId) =>
      _transition(scheduleId, 'calculate');

  @override
  Future<void> complete(
    String scheduleId, {
    required String verificationSummary,
    required String effectivenessResult,
  }) => _transition(
    scheduleId,
    'complete',
    body: {
      'verification_summary': verificationSummary,
      'effectiveness_result': effectivenessResult,
    },
  );

  @override
  Future<void> evaluateGaps(String scheduleId) =>
      _transition(scheduleId, 'evaluate_gaps');

  Future<void> _transition(
    String scheduleId,
    String action, {
    Map<String, dynamic> body = const {},
  }) async {
    await _dio.post<void>(
      '/five-s-schedules/$scheduleId/transitions/$action',
      data: body,
    );
  }

  @override
  Future<FiveSAssessment> assessment(String assessmentId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/five-s-assessments/$assessmentId',
    );
    return FiveSAssessment.fromJson(response.data!);
  }

  @override
  Future<FiveSItem> updateItem(
    String itemId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/five-s-assessment-items/$itemId',
      data: payload,
    );
    return FiveSItem.fromJson(response.data!);
  }

  @override
  Future<List<FiveSArea>> areas() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/five-s-areas',
      queryParameters: {'page_size': 500},
    );
    return (response.data!['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => FiveSArea.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }
}

abstract interface class FiveSEvidenceApi {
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

class HttpFiveSEvidenceApi implements FiveSEvidenceApi {
  HttpFiveSEvidenceApi(this._dio);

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
      '/five-s-assessment-items/$itemId/evidence',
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
      '/five-s-assessment-items/$itemId/evidence',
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
