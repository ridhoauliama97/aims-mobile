import '../../core/http/app_failure.dart';
import '../api/comment_api.dart';
import '../models/comment.dart';

class CommentRepository {
  CommentRepository(this._api);

  final CommentApi _api;

  Future<List<EntityComment>> list({
    required String entityType,
    required String entityId,
  }) => mapDioFailure(
    () => _api.list(entityType: entityType, entityId: entityId),
  );

  Future<EntityComment> create({
    required String entityType,
    required String entityId,
    required String body,
  }) => mapDioFailure(
    () => _api.create(entityType: entityType, entityId: entityId, body: body),
  );
}
