import 'package:dio/dio.dart';

import '../models/lookup_option.dart';

abstract interface class LookupApi {
  Future<List<LookupOption>> options(
    String path, {
    String? query,
    int pageSize = 50,
  });

  Future<Map<String, dynamic>> raw(String path, String id);

  Future<Map<String, String>> organizationUnits();

  Future<Map<String, String>> users();

  Future<Map<String, String>> auditPrograms();
}

class HttpLookupApi implements LookupApi {
  HttpLookupApi(this._dio);

  final Dio _dio;

  @override
  Future<List<LookupOption>> options(
    String path, {
    String? query,
    int pageSize = 50,
  }) async {
    final term = query?.trim() ?? '';
    final response = await _dio.get<Map<String, dynamic>>(
      path.startsWith('/') ? path : '/$path',
      queryParameters: {
        'page': 1,
        'page_size': pageSize,
        'q': ?(term.isEmpty ? null : term),
      },
    );
    return (response.data!['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => LookupOption.fromRow(path, Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<Map<String, dynamic>> raw(String path, String id) async {
    final normalized = path.startsWith('/') ? path : '/$path';
    final response = await _dio.get<Map<String, dynamic>>('$normalized/$id');
    return response.data!;
  }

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
        row['id'] as String:
            row['display_name'] as String? ??
                row['fullname'] as String? ??
                '',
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
