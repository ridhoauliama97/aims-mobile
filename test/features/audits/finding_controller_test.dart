import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/features/audits/finding_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  late Directory dir;
  late OutboxQueue queue;
  late ProviderContainer container;

  const key = (executionId: 'e1', itemId: 'i1');

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-finding-controller');
    queue = OutboxQueue(OutboxStore(LocalStore(dir)));
    await queue.ensureLoaded();
    container = ProviderContainer(
      overrides: [
        outboxQueueProvider.overrideWithValue(queue),
        syncControllerProvider.overrideWith(FakeSyncController.new),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await dir.delete(recursive: true);
  });

  test('submit enqueues a finding with the draft fields', () async {
    final saved = await container
        .read(findingControllerProvider(key).notifier)
        .submit(const FindingDraft(title: 'Judul', description: 'Deskripsi'));

    expect(saved, isTrue);
    expect(queue.pendingCount, 1);
    expect(queue.operations.single.kind.name, 'finding');
    expect(queue.operations.single.payload['title'], 'Judul');
    expect(queue.operations.single.payload['description'], 'Deskripsi');
  });
}
