import '../../core/storage/local_store.dart';
import '../models/capa_detail.dart';
import '../models/capa_summary.dart';
import '../models/page_result.dart';

class CapaCache {
  CapaCache(this._store);

  static const _listPath = 'capa/list.json';

  final LocalStore _store;

  LocalStore get store => _store;

  Future<void> saveList(
    PageResult<CapaSummary> page, {
    required bool append,
  }) async {
    var items = page.items;
    if (append) {
      final existing = await loadList();
      if (existing != null) {
        final seen = <String>{};
        items = [...existing.items, ...page.items]
            .where((capa) => seen.add(capa.id))
            .toList(growable: false);
      }
    }
    await _store.writeJson(_listPath, {
      'page': page.page,
      'page_size': page.pageSize,
      'total': page.total,
      'items': items.map((capa) => capa.toJson()).toList(),
    });
  }

  Future<PageResult<CapaSummary>?> loadList() async {
    final data = await _store.readJson(_listPath);
    if (data == null) {
      return null;
    }
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (row) => CapaSummary.fromJson(
            Map<String, dynamic>.from(row),
          ),
        )
        .toList(growable: false);
    return PageResult(
      items: items,
      page: data['page'] as int? ?? 1,
      pageSize: data['page_size'] as int? ?? items.length,
      total: data['total'] as int? ?? items.length,
    );
  }

  Future<void> saveDetail(CapaDetail detail) =>
      _store.writeJson('capa/capas/${detail.id}.json', detail.toJson());

  Future<CapaDetail?> loadDetail(String id) async {
    final data = await _store.readJson('capa/capas/$id.json');
    return data == null ? null : CapaDetail.fromJson(data);
  }
}
