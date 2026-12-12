import 'package:dio/dio.dart';

abstract interface class LookupApi {
  Future<Map<String, String>> organizationUnits();

  Future<Map<String, String>> users();

  Future<Map<String, String>> auditPrograms();
}

class HttpLookupApi implements LookupApi {
  HttpLookupApi(this._dio);

  final Dio _dio;

  @override
  Future<Map<String, String>> organizationUnits() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/organization-units',
      queryParameters: {'page_size': 500},
    );
    return {
      for (final row in (response.data!['items'] as List? ?? const []).whereType<Map>())
        row['id'] as String: row['name'] as String? ?? '',
    };
  }

  @override
  Future<Map<String, String>> users() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/users',
      queryParameters: {'page_size': 500},
    );
    return {
      for (final row in (response.data!['items'] as List? ?? const []).whereType<Map>())
        row['id'] as String: row['fullname'] as String? ?? '',
    };
  }

  @override
  Future<Map<String, String>> auditPrograms() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/audit-programs',
      queryParameters: {'page_size': 500},
    );
    return {
      for (final row in (response.data!['items'] as List? ?? const []).whereType<Map>())
        row['id'] as String: row['name'] as String? ?? '',
    };
  }
}
