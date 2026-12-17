import 'package:dio/dio.dart';

import '../models/audit_log.dart';

abstract interface class AuditLogApi {
  Future<List<AuditLogEntry>> list({int page = 1, int pageSize = 50});
}

class HttpAuditLogApi implements AuditLogApi {
  HttpAuditLogApi(this._dio);

  final Dio _dio;

  @override
  Future<List<AuditLogEntry>> list({int page = 1, int pageSize = 50}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/audit-logs',
      queryParameters: {'page': page, 'page_size': pageSize},
    );
    return (response.data?['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => AuditLogEntry.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }
}
