import '../../core/storage/local_store.dart';
import 'outbox_operation.dart';

class OutboxStore {
  OutboxStore(this._store);

  static const _path = 'outbox.json';

  final LocalStore _store;

  Future<List<OutboxOperation>> load() async {
    final rows = await _store.readJsonList(_path);
    if (rows == null) {
      return [];
    }
    return rows
        .whereType<Map>()
        .map((row) => OutboxOperation.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Future<void> save(List<OutboxOperation> operations) =>
      _store.writeJson(_path, operations.map((operation) => operation.toJson()).toList());
}
