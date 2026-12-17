import 'package:dio/dio.dart';

import '../models/audit_program.dart';

abstract interface class AuditProgramApi {
  Future<List<AuditProgram>> list({int page = 1, int pageSize = 50});

  Future<void> updateStatus(String id, String status);
}

class HttpAuditProgramApi implements AuditProgramApi {
  HttpAuditProgramApi(this._dio);

  final Dio _dio;

  @override
  Future<List<AuditProgram>> list({int page = 1, int pageSize = 50}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/audit-programs',
      queryParameters: {'page': page, 'page_size': pageSize},
    );
    return (response.data?['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => AuditProgram.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<void> updateStatus(String id, String status) async {
    await _dio.patch<void>('/audit-programs/$id', data: {'status': status});
  }
}
