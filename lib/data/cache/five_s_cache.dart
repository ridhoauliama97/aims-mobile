import '../../core/storage/local_store.dart';
import '../models/five_s_assessment.dart';
import '../models/five_s_schedule.dart';
import '../models/page_result.dart';

class FiveSCache {
  FiveSCache(this._store);

  static const _listPath = 'five-s/schedules.json';
  static const _areasPath = 'five-s/areas.json';

  final LocalStore _store;

  LocalStore get store => _store;

  Future<void> saveSchedules(
    PageResult<FiveSScheduleSummary> page, {
    required bool append,
  }) async {
    var items = page.items;
    if (append) {
      final existing = await loadSchedules();
      if (existing != null) {
        final seen = <String>{};
        items = [...existing.items, ...page.items]
            .where((schedule) => seen.add(schedule.id))
            .toList(growable: false);
      }
    }
    await _store.writeJson(_listPath, {
      'page': page.page,
      'page_size': page.pageSize,
      'total': page.total,
      'items': items.map((schedule) => schedule.toJson()).toList(),
    });
  }

  Future<PageResult<FiveSScheduleSummary>?> loadSchedules() async {
    final data = await _store.readJson(_listPath);
    if (data == null) {
      return null;
    }
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (row) => FiveSScheduleSummary.fromJson(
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

  Future<void> saveSchedule(FiveSScheduleDetail schedule) =>
      _store.writeJson('five-s/schedules/${schedule.id}.json', schedule.toJson());

  Future<FiveSScheduleDetail?> loadSchedule(String id) async {
    final data = await _store.readJson('five-s/schedules/$id.json');
    return data == null ? null : FiveSScheduleDetail.fromJson(data);
  }

  Future<void> saveAssessment(FiveSAssessment assessment) =>
      _store.writeJson('five-s/assessments/${assessment.id}.json', assessment.toJson());

  Future<FiveSAssessment?> loadAssessment(String id) async {
    final data = await _store.readJson('five-s/assessments/$id.json');
    return data == null ? null : FiveSAssessment.fromJson(data);
  }

  Future<void> saveAreas(List<FiveSArea> areas) => _store.writeJson(_areasPath, {
    'items': areas.map((area) => area.toJson()).toList(),
  });

  Future<List<FiveSArea>?> loadAreas() async {
    final data = await _store.readJson(_areasPath);
    if (data == null) {
      return null;
    }
    return (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => FiveSArea.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }
}
