import 'package:uuid/uuid.dart';

import 'outbox_operation.dart';
import 'outbox_store.dart';

class OutboxQueue {
  OutboxQueue(this._store, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final OutboxStore _store;
  final Uuid _uuid;
  List<OutboxOperation> _operations = [];
  bool _loaded = false;
  final Set<String> _inFlight = {};

  List<OutboxOperation> get operations => List.unmodifiable(_operations);

  int get pendingCount => _operations.length;

  Future<void> ensureLoaded() async {
    if (_loaded) {
      return;
    }
    _operations = await _store.load();
    _loaded = true;
  }

  List<OutboxOperation> pendingForItem(String itemId) => _operations
      .where((operation) => operation.entityId == itemId)
      .toList(growable: false);

  void markInFlight(String id) => _inFlight.add(id);

  void clearInFlight(String id) => _inFlight.remove(id);

  bool isInFlight(String id) => _inFlight.contains(id);

  Future<void> enqueueRespond(
    String executionId,
    String itemId,
    String response,
    String? remarks, {
    Map<String, dynamic>? previousResponse,
  }) async {
    await ensureLoaded();
    final index = _operations.indexWhere(
      (operation) => operation.kind == OutboxKind.respond && operation.entityId == itemId,
    );
    if (index >= 0 && !_inFlight.contains(_operations[index].id)) {
      final previous = _operations[index].payload['previous_response'];
      _operations[index] = _operations[index].copyWith(
        payload: {
          'response': response,
          'remarks': remarks,
          if (previous is Map) 'previous_response': previous,
        },
        failed: false,
        clearError: true,
      );
    } else {
      _operations.add(
        OutboxOperation(
          id: _uuid.v4(),
          kind: OutboxKind.respond,
          executionId: executionId,
          entityId: itemId,
          payload: {
            'response': response,
            'remarks': remarks,
            'previous_response': ?previousResponse,
          },
          createdAt: DateTime.now(),
        ),
      );
    }
    await _persist();
  }

  Future<void> enqueueFinding(
    String executionId,
    String itemId,
    Map<String, dynamic> payload,
  ) async {
    await ensureLoaded();
    _operations.add(
      OutboxOperation(
        id: _uuid.v4(),
        kind: OutboxKind.finding,
        executionId: executionId,
        entityId: itemId,
        payload: payload,
        createdAt: DateTime.now(),
      ),
    );
    await _persist();
  }

  Future<void> enqueueEvidence(
    String executionId,
    String itemId, {
    required String mediaPath,
    required String fileName,
    required String contentType,
    required String idempotencyKey,
    OutboxModule module = OutboxModule.audit,
    String? evidenceRole,
  }) async {
    await ensureLoaded();
    _operations.add(
      OutboxOperation(
        id: _uuid.v4(),
        kind: OutboxKind.evidence,
        module: module,
        executionId: executionId,
        entityId: itemId,
        mediaPath: mediaPath,
        fileName: fileName,
        contentType: contentType,
        idempotencyKey: idempotencyKey,
        evidenceRole: evidenceRole,
        createdAt: DateTime.now(),
      ),
    );
    await _persist();
  }

  Future<void> enqueueFiveSItem(
    String assessmentId,
    String itemId,
    Map<String, dynamic> payload,
  ) async {
    await ensureLoaded();
    final index = _operations.indexWhere(
      (operation) =>
          operation.kind == OutboxKind.fiveSItem &&
          operation.entityId == itemId,
    );
    if (index >= 0 && !_inFlight.contains(_operations[index].id)) {
      _operations[index] = _operations[index].copyWith(
        payload: {..._operations[index].payload, ...payload},
        failed: false,
        clearError: true,
      );
    } else {
      _operations.add(
        OutboxOperation(
          id: _uuid.v4(),
          kind: OutboxKind.fiveSItem,
          module: OutboxModule.fiveS,
          executionId: assessmentId,
          entityId: itemId,
          payload: payload,
          createdAt: DateTime.now(),
        ),
      );
    }
    await _persist();
  }

  Future<void> enqueueP3Item(
    String assessmentId,
    String itemId,
    Map<String, dynamic> payload,
  ) async {
    await ensureLoaded();
    final index = _operations.indexWhere(
      (operation) =>
          operation.kind == OutboxKind.p3Item &&
          operation.entityId == itemId,
    );
    if (index >= 0 && !_inFlight.contains(_operations[index].id)) {
      _operations[index] = _operations[index].copyWith(
        payload: {..._operations[index].payload, ...payload},
        failed: false,
        clearError: true,
      );
    } else {
      _operations.add(
        OutboxOperation(
          id: _uuid.v4(),
          kind: OutboxKind.p3Item,
          module: OutboxModule.p3,
          executionId: assessmentId,
          entityId: itemId,
          payload: payload,
          createdAt: DateTime.now(),
        ),
      );
    }
    await _persist();
  }

  Future<void> enqueueCapaField(
    String capaId,
    Map<String, dynamic> payload,
  ) async {
    await ensureLoaded();
    final index = _operations.indexWhere(
      (operation) =>
          operation.kind == OutboxKind.capaField &&
          operation.entityId == capaId,
    );
    if (index >= 0 && !_inFlight.contains(_operations[index].id)) {
      _operations[index] = _operations[index].copyWith(
        payload: {..._operations[index].payload, ...payload},
        failed: false,
        clearError: true,
      );
    } else {
      _operations.add(
        OutboxOperation(
          id: _uuid.v4(),
          kind: OutboxKind.capaField,
          module: OutboxModule.capa,
          executionId: capaId,
          entityId: capaId,
          payload: payload,
          createdAt: DateTime.now(),
        ),
      );
    }
    await _persist();
  }

  Future<void> remove(String id) async {
    await ensureLoaded();
    _operations.removeWhere((operation) => operation.id == id);
    _inFlight.remove(id);
    await _persist();
  }

  Future<void> discard(String id) async {
    await ensureLoaded();
    final operation = _operations.firstWhere((item) => item.id == id);
    if (operation.kind == OutboxKind.respond) {
      _operations.removeWhere(
        (item) =>
            item.executionId == operation.executionId &&
            item.entityId == operation.entityId,
      );
    } else {
      _operations.removeWhere((item) => item.id == id);
    }
    _inFlight.remove(id);
    await _persist();
  }

  Future<void> markFailed(String id, String message) async {
    await ensureLoaded();
    final index = _operations.indexWhere((operation) => operation.id == id);
    if (index < 0) {
      return;
    }
    _operations[index] = _operations[index].copyWith(
      attempts: _operations[index].attempts + 1,
      lastError: message,
      failed: true,
    );
    await _persist();
  }

  Future<void> retry(String id) async {
    await ensureLoaded();
    final index = _operations.indexWhere((operation) => operation.id == id);
    if (index < 0) {
      return;
    }
    _operations[index] = _operations[index].copyWith(
      failed: false,
      clearError: true,
    );
    await _persist();
  }

  Future<void> _persist() => _store.save(_operations);
}
