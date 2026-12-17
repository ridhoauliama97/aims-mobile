import '../../core/http/app_failure.dart';
import '../api/search_api.dart';
import '../models/search.dart';

class SearchRepository {
  SearchRepository(this._api);

  final SearchApi _api;

  Future<List<AppSearchGroup>> search(String query) =>
      mapDioFailure(() => _api.search(query));
}
