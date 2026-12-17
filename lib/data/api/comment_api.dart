import 'package:dio/dio.dart';

import '../models/comment.dart';

abstract interface class CommentApi {
  Future<List<EntityComment>> list({
    required String entityType,
    required String entityId,
  });

  Future<EntityComment> create({
    required String entityType,
    required String entityId,
    required String body,
  });
}

class HttpCommentApi implements CommentApi {
  HttpCommentApi(this._dio);

  final Dio _dio;

  @override
  Future<List<EntityComment>> list({
    required String entityType,
    required String entityId,
  }) async {
    final response = await _dio.get<List<dynamic>>(
      '/comments',
      queryParameters: {'entity_type': entityType, 'entity_id': entityId},
    );
    return (response.data ?? const [])
        .whereType<Map>()
        .map((row) => EntityComment.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Future<EntityComment> create({
    required String entityType,
    required String entityId,
    required String body,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/comments',
      data: {'entity_type': entityType, 'entity_id': entityId, 'body': body},
    );
    return EntityComment.fromJson(response.data!);
  }
}
