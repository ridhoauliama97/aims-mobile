import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/attachment.dart';
import '../models/capa_detail.dart';
import '../models/capa_summary.dart';
import '../models/page_result.dart';

abstract interface class CapaApi {
  Future<PageResult<CapaSummary>> list({
    int page = 1,
    int pageSize = 50,
    String? status,
    String? sourceModule,
  });

  Future<CapaSummary> createCapa(String findingId, Map<String, dynamic> payload);

  Future<CapaDetail> detail(String id);

  Future<CapaSummary> updateFields(String id, Map<String, dynamic> payload);

  Future<CapaRootCause> addRootCause(String id, Map<String, dynamic> payload);

  Future<CapaRootCause> updateRootCause(
    String id,
    String rootCauseId,
    Map<String, dynamic> payload,
  );

  Future<void> deleteRootCause(String id, String rootCauseId);

  Future<CapaSummary> changeDueDate(String id, DateTime dueDate, String reason);

  Future<CapaSummary> transition(
    String id,
    String action, {
    String? comment,
  });

  Future<CapaEffectivenessReview> recordEffectiveness(
    String id, {
    required bool isEffective,
    String? comment,
  });
}

class HttpCapaApi implements CapaApi {
  HttpCapaApi(this._dio);

  final Dio _dio;

  @override
  Future<PageResult<CapaSummary>> list({
    int page = 1,
    int pageSize = 50,
    String? status,
    String? sourceModule,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'page_size': pageSize,
    };
    if (status != null) {
      query['status'] = status;
    }
    if (sourceModule != null) {
      query['source_module'] = sourceModule;
    }
    final response = await _dio.get<Map<String, dynamic>>(
      '/corrective-actions',
      queryParameters: query,
    );
    final data = response.data!;
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => CapaSummary.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
    return PageResult(
      items: items,
      page: data['page'] as int? ?? page,
      pageSize: data['page_size'] as int? ?? pageSize,
      total: data['total'] as int? ?? items.length,
    );
  }

  @override
  Future<CapaSummary> createCapa(
    String findingId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/findings/$findingId/corrective-actions',
      data: payload,
    );
    return CapaSummary.fromJson(response.data!);
  }

  @override
  Future<CapaDetail> detail(String id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/corrective-actions/$id',
    );
    return CapaDetail.fromJson(response.data!);
  }

  @override
  Future<CapaSummary> updateFields(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/corrective-actions/$id',
      data: payload,
    );
    return CapaSummary.fromJson(response.data!);
  }

  @override
  Future<CapaRootCause> addRootCause(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/corrective-actions/$id/root-causes',
      data: payload,
    );
    return CapaRootCause.fromJson(response.data!);
  }

  @override
  Future<CapaRootCause> updateRootCause(
    String id,
    String rootCauseId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/corrective-actions/$id/root-causes/$rootCauseId',
      data: payload,
    );
    return CapaRootCause.fromJson(response.data!);
  }

  @override
  Future<void> deleteRootCause(String id, String rootCauseId) async {
    await _dio.delete<void>(
      '/corrective-actions/$id/root-causes/$rootCauseId',
    );
  }

  @override
  Future<CapaSummary> changeDueDate(
    String id,
    DateTime dueDate,
    String reason,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/corrective-actions/$id/due-date',
      data: {'due_date': _dateOnly(dueDate), 'reason': reason},
    );
    return CapaSummary.fromJson(response.data!);
  }

  @override
  Future<CapaSummary> transition(
    String id,
    String action, {
    String? comment,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/corrective-actions/$id/transitions/$action',
      data: {
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
      },
    );
    return CapaSummary.fromJson(response.data!);
  }

  @override
  Future<CapaEffectivenessReview> recordEffectiveness(
    String id, {
    required bool isEffective,
    String? comment,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/corrective-actions/$id/effectiveness-reviews',
      data: {
        'is_effective': isEffective,
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
      },
    );
    return CapaEffectivenessReview.fromJson(response.data!);
  }
}

abstract interface class CapaEvidenceApi {
  Future<List<Attachment>> list(String capaId);

  Future<Attachment> upload(
    String capaId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
    required String role,
  });

  Future<Uint8List> download(String attachmentId);
}

class HttpCapaEvidenceApi implements CapaEvidenceApi {
  HttpCapaEvidenceApi(this._dio);

  final Dio _dio;

  @override
  Future<List<Attachment>> list(String capaId) async {
    final response = await _dio.get<List<dynamic>>(
      '/corrective-actions/$capaId/evidence',
    );
    return (response.data ?? const [])
        .whereType<Map>()
        .map((row) => Attachment.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<Attachment> upload(
    String capaId,
    File file, {
    required String idempotencyKey,
    required String fileName,
    required String contentType,
    required String role,
  }) async {
    final length = await file.length();
    final response = await _dio.post<Map<String, dynamic>>(
      '/corrective-actions/$capaId/evidence',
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

String _dateOnly(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
