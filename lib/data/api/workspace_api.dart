import 'package:dio/dio.dart';

import '../models/workspace.dart';

abstract interface class WorkspaceApi {
  Future<List<SavedView>> savedViews(String scope);

  Future<void> saveView({
    required String scope,
    required String name,
    required String search,
  });

  Future<void> deleteSavedView(String id);

  Future<List<WorkspaceFavorite>> favorites();

  Future<void> removeFavorite(String href);
}

class HttpWorkspaceApi implements WorkspaceApi {
  HttpWorkspaceApi(this._dio);

  final Dio _dio;

  @override
  Future<List<SavedView>> savedViews(String scope) async {
    final response = await _dio.get<List<dynamic>>(
      '/me/saved-views',
      queryParameters: {'scope': scope},
    );
    return (response.data ?? const [])
        .whereType<Map>()
        .map((row) => SavedView.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<void> saveView({
    required String scope,
    required String name,
    required String search,
  }) async {
    await _dio.post<void>(
      '/me/saved-views',
      data: {'scope': scope, 'name': name, 'search': search, 'filters': {}},
    );
  }

  @override
  Future<void> deleteSavedView(String id) async {
    await _dio.delete<void>('/me/saved-views/$id');
  }

  @override
  Future<List<WorkspaceFavorite>> favorites() async {
    final response = await _dio.get<List<dynamic>>('/me/favorites');
    return (response.data ?? const [])
        .whereType<Map>()
        .map(
          (row) => WorkspaceFavorite.fromJson(Map<String, dynamic>.from(row)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> removeFavorite(String href) async {
    await _dio.delete<void>('/me/favorites', queryParameters: {'href': href});
  }
}
