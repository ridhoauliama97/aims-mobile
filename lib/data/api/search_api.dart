import 'package:dio/dio.dart';

import '../models/search.dart';

abstract interface class SearchApi {
  Future<List<AppSearchGroup>> search(String query);
}

class HttpSearchApi implements SearchApi {
  HttpSearchApi(this._dio);

  final Dio _dio;

  @override
  Future<List<AppSearchGroup>> search(String query) async {
    final response = await _dio.get<List<dynamic>>(
      '/search',
      queryParameters: {'q': query},
    );
    return (response.data ?? const [])
        .whereType<Map>()
        .map((row) => AppSearchGroup.fromJson(Map<String, dynamic>.from(row)))
        .where((group) => group.hits.isNotEmpty)
        .toList(growable: false);
  }
}
