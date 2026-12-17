import '../../core/http/app_failure.dart';
import '../api/capa_api.dart';
import '../cache/capa_cache.dart';
import '../models/attachment.dart';
import '../models/capa_detail.dart';
import '../models/capa_summary.dart';
import '../models/page_result.dart';

class CapaRepository {
  CapaRepository(this._api, this._cache, {this.evidenceApi});

  final CapaApi _api;
  final CapaCache _cache;
  final CapaEvidenceApi? evidenceApi;

  Future<PageResult<CapaSummary>?> cachedList() => _cache.loadList();

  Future<PageResult<CapaSummary>> fetchFirstPage({
    String? sourceModule,
    bool cache = true,
  }) async {
    final page = await mapDioFailure(() => _api.list(sourceModule: sourceModule));
    if (cache) {
      await _cache.saveList(page, append: false);
    }
    return page;
  }

  Future<PageResult<CapaSummary>> fetchNextPage(
    int page, {
    String? sourceModule,
    bool cache = true,
  }) async {
    final result = await mapDioFailure(
      () => _api.list(page: page, sourceModule: sourceModule),
    );
    if (cache) {
      await _cache.saveList(result, append: true);
    }
    return result;
  }

  Future<List<CapaSummary>> listAll() async {
    final items = <CapaSummary>[];
    var page = 1;
    while (page <= 20) {
      final result = await mapDioFailure(
        () => _api.list(page: page, pageSize: 50),
      );
      items.addAll(result.items);
      if (items.length >= result.total || result.items.isEmpty) {
        break;
      }
      page += 1;
    }
    return List.unmodifiable(items);
  }

  Future<CapaSummary> createCapa(
    String findingId,
    Map<String, dynamic> payload,
  ) => mapDioFailure(() => _api.createCapa(findingId, payload));

  Future<CapaDetail?> cachedDetail(String id) => _cache.loadDetail(id);

  Future<CapaDetail> refreshDetail(String id) async {
    final detail = await mapDioFailure(() => _api.detail(id));
    await _cache.saveDetail(detail);
    return detail;
  }

  Future<CapaSummary> updateFields(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final row = await mapDioFailure(() => _api.updateFields(id, payload));
    final cached = await _cache.loadDetail(id);
    if (cached != null) {
      await _cache.saveDetail(cached.mergeSummary(row));
    }
    return row;
  }

  Future<CapaDetail> updateLocalFields(String id, CapaFieldUpdate update) async {
    final current = await _cache.loadDetail(id);
    if (current == null) {
      throw StateError('CAPA $id is not cached.');
    }
    final updated = update.applyTo(current);
    await _cache.saveDetail(updated);
    return updated;
  }

  Future<CapaRootCause> addRootCause(
    String id,
    Map<String, dynamic> payload,
  ) => mapDioFailure(() => _api.addRootCause(id, payload));

  Future<CapaRootCause> updateRootCause(
    String id,
    String rootCauseId,
    Map<String, dynamic> payload,
  ) => mapDioFailure(() => _api.updateRootCause(id, rootCauseId, payload));

  Future<void> deleteRootCause(String id, String rootCauseId) =>
      mapDioFailure(() => _api.deleteRootCause(id, rootCauseId));

  Future<CapaSummary> changeDueDate(
    String id,
    DateTime dueDate,
    String reason,
  ) => mapDioFailure(() => _api.changeDueDate(id, dueDate, reason));

  Future<CapaSummary> transition(
    String id,
    String action, {
    String? comment,
  }) => mapDioFailure(() => _api.transition(id, action, comment: comment));

  Future<CapaEffectivenessReview> recordEffectiveness(
    String id, {
    required bool isEffective,
    String? comment,
  }) => mapDioFailure(
    () => _api.recordEffectiveness(
      id,
      isEffective: isEffective,
      comment: comment,
    ),
  );

  Future<List<Attachment>> evidenceList(String id) async {
    final api = evidenceApi;
    if (api == null) {
      return const [];
    }
    return mapDioFailure(() => api.list(id));
  }
}
