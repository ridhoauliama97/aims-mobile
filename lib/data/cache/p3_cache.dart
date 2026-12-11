import '../../core/storage/local_store.dart';
import '../models/p3_assessment.dart';
import '../models/p3_schedule.dart';
import '../models/page_result.dart';

class P3Cache {
  P3Cache(this._store);

  static const _listPath = 'p3/schedules.json';
  static const _employeesPath = 'p3/employees.json';

  final LocalStore _store;

  LocalStore get store => _store;

  Future<void> saveSchedules(
    PageResult<P3ScheduleSummary> page, {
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

  Future<PageResult<P3ScheduleSummary>?> loadSchedules() async {
    final data = await _store.readJson(_listPath);
    if (data == null) {
      return null;
    }
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (row) => P3ScheduleSummary.fromJson(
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

  Future<void> saveSchedule(P3ScheduleDetail schedule) =>
      _store.writeJson('p3/schedules/${schedule.id}.json', schedule.toJson());

  Future<P3ScheduleDetail?> loadSchedule(String id) async {
    final data = await _store.readJson('p3/schedules/$id.json');
    return data == null ? null : P3ScheduleDetail.fromJson(data);
  }

  Future<void> saveAssessment(P3Assessment assessment) =>
      _store.writeJson('p3/assessments/${assessment.id}.json', assessment.toJson());

  Future<P3Assessment?> loadAssessment(String id) async {
    final data = await _store.readJson('p3/assessments/$id.json');
    return data == null ? null : P3Assessment.fromJson(data);
  }

  Future<void> saveEmployees(Map<String, String> employees) =>
      _store.writeJson(_employeesPath, {'items': employees});

  Future<Map<String, String>?> loadEmployees() async {
    final data = await _store.readJson(_employeesPath);
    if (data == null) {
      return null;
    }
    final items = data['items'];
    if (items is! Map) {
      return const {};
    }
    return {
      for (final entry in items.entries)
        '${entry.key}': '${entry.value ?? ''}',
    };
  }
}
