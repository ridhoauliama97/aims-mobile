import 'package:dio/dio.dart';

import '../models/admin.dart';
import '../models/page_result.dart';

abstract interface class AdminApi {
  Future<PageResult<AdminUser>> users({
    String? q,
    String? status,
    int pageSize = 500,
  });

  Future<AdminUser> user(String id);

  Future<AdminUser> createUser({
    required String username,
    required String displayName,
    String? email,
    required String password,
    required String status,
  });

  Future<AdminUser> updateUser({
    required String id,
    required String displayName,
    String? email,
    required String status,
  });

  Future<void> resetUserPassword({
    required String id,
    required String newPassword,
  });

  Future<PageResult<AdminOrgUnit>> orgUnits({
    String? q,
    String? unitType,
    int pageSize = 500,
  });

  Future<AdminOrgUnit> orgUnit(String id);

  Future<AdminOrgUnit> createOrgUnit({
    required String unitType,
    String? parentUnitId,
    required String code,
    required String name,
    required bool isActive,
  });

  Future<AdminOrgUnit> updateOrgUnit({
    required String id,
    required String name,
    required bool isActive,
  });
}

class HttpAdminApi implements AdminApi {
  HttpAdminApi(this._dio);

  final Dio _dio;

  @override
  Future<PageResult<AdminUser>> users({
    String? q,
    String? status,
    int pageSize = 500,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/users',
      queryParameters: {
        'page': 1,
        'page_size': pageSize,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    return _page(response.data!, AdminUser.fromJson);
  }

  @override
  Future<AdminUser> user(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/users/$id');
    return AdminUser.fromJson(response.data!);
  }

  @override
  Future<AdminUser> createUser({
    required String username,
    required String displayName,
    String? email,
    required String password,
    required String status,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/users',
      data: {
        'username': username,
        'display_name': displayName,
        if (email != null && email.isNotEmpty) 'email': email,
        'password': password,
        'status': status,
      },
    );
    return AdminUser.fromJson(response.data!);
  }

  @override
  Future<AdminUser> updateUser({
    required String id,
    required String displayName,
    String? email,
    required String status,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/users/$id',
      data: {'display_name': displayName, 'email': email, 'status': status},
    );
    return AdminUser.fromJson(response.data!);
  }

  @override
  Future<void> resetUserPassword({
    required String id,
    required String newPassword,
  }) async {
    await _dio.post<void>(
      '/users/$id/password',
      data: {'new_password': newPassword},
    );
  }

  @override
  Future<PageResult<AdminOrgUnit>> orgUnits({
    String? q,
    String? unitType,
    int pageSize = 500,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/organization-units',
      queryParameters: {
        'page': 1,
        'page_size': pageSize,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (unitType != null && unitType.isNotEmpty) 'unit_type': unitType,
      },
    );
    return _page(response.data!, AdminOrgUnit.fromJson);
  }

  @override
  Future<AdminOrgUnit> orgUnit(String id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/organization-units/$id',
    );
    return AdminOrgUnit.fromJson(response.data!);
  }

  @override
  Future<AdminOrgUnit> createOrgUnit({
    required String unitType,
    String? parentUnitId,
    required String code,
    required String name,
    required bool isActive,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/organization-units',
      data: {
        'unit_type': unitType,
        'parent_unit_id': parentUnitId,
        'code': code,
        'name': name,
        'is_active': isActive,
      },
    );
    return AdminOrgUnit.fromJson(response.data!);
  }

  @override
  Future<AdminOrgUnit> updateOrgUnit({
    required String id,
    required String name,
    required bool isActive,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/organization-units/$id',
      data: {'name': name, 'is_active': isActive},
    );
    return AdminOrgUnit.fromJson(response.data!);
  }
}

PageResult<T> _page<T>(
  Map<String, dynamic> json,
  T Function(Map<String, dynamic>) parse,
) {
  final items = (json['items'] as List? ?? const [])
      .whereType<Map>()
      .map((row) => parse(Map<String, dynamic>.from(row)))
      .toList(growable: false);
  return PageResult<T>(
    items: items,
    page: (json['page'] as num?)?.toInt() ?? 1,
    pageSize: (json['page_size'] as num?)?.toInt() ?? items.length,
    total: (json['total'] as num?)?.toInt() ?? items.length,
  );
}
