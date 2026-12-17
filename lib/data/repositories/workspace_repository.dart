import '../../core/http/app_failure.dart';
import '../api/workspace_api.dart';
import '../models/workspace.dart';

class WorkspaceRepository {
  WorkspaceRepository(this._api);

  final WorkspaceApi _api;

  Future<List<SavedView>> savedViews(String scope) =>
      mapDioFailure(() => _api.savedViews(scope));

  Future<void> saveView({
    required String scope,
    required String name,
    required String search,
  }) => mapDioFailure(() => _api.saveView(scope: scope, name: name, search: search));

  Future<void> deleteSavedView(String id) =>
      mapDioFailure(() => _api.deleteSavedView(id));

  Future<List<WorkspaceFavorite>> favorites() =>
      mapDioFailure(_api.favorites);

  Future<void> removeFavorite(String href) =>
      mapDioFailure(() => _api.removeFavorite(href));
}
