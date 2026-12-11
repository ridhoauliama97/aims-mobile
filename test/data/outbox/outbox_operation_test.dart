import 'package:aims_mobile/data/outbox/outbox_operation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('old operations without module default to audit', () {
    final op = OutboxOperation.fromJson({
      'id': 'o1',
      'kind': 'respond',
      'execution_id': 'e1',
      'entity_id': 'i1',
      'payload': {'response': 'comply'},
      'created_at': '2026-12-01T00:00:00.000Z',
    });
    expect(op.module, OutboxModule.audit);
    expect(op.evidenceRole, isNull);
  });

  test('round-trips module and evidence role', () {
    final op = OutboxOperation(
      id: 'o1',
      kind: OutboxKind.evidence,
      module: OutboxModule.fiveS,
      executionId: 'ae1',
      entityId: 'i1',
      evidenceRole: 'before',
      createdAt: DateTime.utc(2026, 12, 1),
    );
    final restored = OutboxOperation.fromJson(op.toJson());
    expect(restored.module, OutboxModule.fiveS);
    expect(restored.evidenceRole, 'before');
  });
}
