import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/attachment.dart';
import '../models/finding.dart';
import '../models/finding_detail.dart';
import '../models/page_result.dart';

abstract interface class FindingApi {
  Future<PageResult<Finding>> list({
    int page = 1,
    int pageSize = 50,
    String? status,
    String? sourceModule,
  });

  Future<List<Finding>> myFindings();

  Future<Finding> create(FindingDraft draft);

  Future<Finding> update(String id, Map<String, dynamic> payload);

  Future<FindingDetail> detail(String id);

  Future<Finding> transition(
    String id,
    String action, {
    String? comment,
    String? assigneeUserId,
    String? assigneeEmployeeId,
    String? assigneeOrganizationUnitId,
  });
}

class HttpFindingApi implements FindingApi {
  HttpFindingApi(this._dio);

  final Dio _dio;

  @override
  Future<PageResult<Finding>> list({
    int page = 1,
    int pageSize = 50,
    String? status,
    String? sourceModule,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/findings',
      queryParameters: {
        'page': page,
        'page_size': pageSize,
        'status': ?status,
        'source_module': ?sourceModule,
      },
    );
    final data = response.data!;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => Finding.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
    return PageResult(
      items: items,
      page: data['page'] as int? ?? page,
      pageSize: data['page_size'] as int? ?? pageSize,
      total: data['total'] as int? ?? items.length,
    );
  }

  @override
  Future<List<Finding>> myFindings() async {
    final response = await _dio.get<Map<String, dynamic>>('/home/my-work');
    return (response.data?['my_tasks'] as List? ?? const [])
        .whereType<Map>()
        .where((row) => row['type'] == 'finding')
        .map((row) => Finding.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<Finding> create(FindingDraft draft) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/findings',
      data: draft.toJson(),
    );
    return Finding.fromJson(response.data!);
  }

  @override
  Future<FindingDetail> detail(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/findings/$id');
    return FindingDetail.fromJson(response.data!);
  }

  @override
  Future<Finding> update(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/findings/$id',
      data: payload,
    );
    return Finding.fromJson(response.data!);
  }

  @override
  Future<Finding> transition(
    String id,
    String action, {
    String? comment,
    String? assigneeUserId,
    String? assigneeEmployeeId,
    String? assigneeOrganizationUnitId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/findings/$id/transitions/$action',
      data: {
        'comment': ?comment,
        'assignee_user_id': ?assigneeUserId,
        'assignee_employee_id': ?assigneeEmployeeId,
        'assignee_organization_unit_id': ?assigneeOrganizationUnitId,
      },
    );
    return Finding.fromJson(response.data!);
  }
}

abstract interface class FindingEvidenceApi {
  Future<List<Attachment>> list(String findingId);

  Future<Attachment> upload(
    String findingId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
    required String role,
  });

  Future<Uint8List> download(String attachmentId);
}

class HttpFindingEvidenceApi implements FindingEvidenceApi {
  HttpFindingEvidenceApi(this._dio);

  final Dio _dio;

  @override
  Future<List<Attachment>> list(String findingId) async {
    final response = await _dio.get<List<dynamic>>(
      '/findings/$findingId/evidence',
    );
    return (response.data ?? const [])
        .whereType<Map>()
        .map((row) => Attachment.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<Attachment> upload(
    String findingId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
    required String role,
  }) async {
    final length = await file.length();
    final response = await _dio.post<Map<String, dynamic>>(
      '/findings/$findingId/evidence',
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
  Future<Uint8List> download(String attachmentId) async {
    final response = await _dio.get<List<int>>(
      '/attachments/$attachmentId/download',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const []);
  }
}
