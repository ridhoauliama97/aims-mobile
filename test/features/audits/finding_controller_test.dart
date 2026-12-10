import 'dart:async';
import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/connectivity/connectivity_monitor.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/features/audits/finding_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _FakeConnectivity implements ConnectivityMonitor {
  bool online = true;
  final controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onOnline => controller.stream;

  @override
  Future<bool> isOnline() async => online;
}

void main() {
  late Directory dir;
  late AuditCache cache;
  late FakeAuditExecutionApi api;
  late _FakeConnectivity connectivity;
  late ProviderContainer container;

  const key = (executionId: 'e1', itemId: 'i1');

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-finding-controller');
    cache = AuditCache(LocalStore(dir));
    await cache.saveExecution(executionFixture());
    api = FakeAuditExecutionApi();
    connectivity = _FakeConnectivity();
    container = ProviderContainer(
      overrides: [
        auditCacheProvider.overrideWithValue(cache),
        auditExecutionApiProvider.overrideWithValue(api),
        connectivityMonitorProvider.overrideWithValue(connectivity),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await connectivity.controller.close();
    await dir.delete(recursive: true);
  });

  test('submit calls the API and stores the finding in the cache', () async {
    final saved = await container
        .read(findingControllerProvider(key).notifier)
        .submit(const FindingDraft(title: 'Judul', description: 'Deskripsi'));

    expect(saved, isTrue);
    expect(api.findingCalls, 1);
    final cached = await cache.loadExecution('e1');
    expect(cached!.items.first.finding?.findingNo, 'F-1');
  });

  test('a 403 is surfaced and does not pop as saved', () async {
    api.findingError = const AppFailure(message: 'Forbidden', statusCode: 403);

    final saved = await container
        .read(findingControllerProvider(key).notifier)
        .submit(const FindingDraft(description: 'Deskripsi'));

    expect(saved, isFalse);
    final state = container.read(findingControllerProvider(key));
    expect(state.error?.message, 'Forbidden');
  });

  test('a 409 already-has-finding is reconciled as success', () async {
    api.findingError = const AppFailure(
      message: 'This response already has a finding',
      statusCode: 409,
    );
    api.result = executionFixture(
      finding: const AuditFindingRef(
        id: 'f-auto',
        findingNo: 'F-AUTO',
        status: 'open',
        title: 'Temuan otomatis',
      ),
    );

    final saved = await container
        .read(findingControllerProvider(key).notifier)
        .submit(const FindingDraft(description: 'Deskripsi'));

    expect(saved, isTrue);
    final cached = await cache.loadExecution('e1');
    expect(cached!.items.first.finding?.findingNo, 'F-AUTO');
  });

  test('offline submission is refused before calling the API', () async {
    connectivity.online = false;

    final saved = await container
        .read(findingControllerProvider(key).notifier)
        .submit(const FindingDraft(description: 'Deskripsi'));

    expect(saved, isFalse);
    expect(api.findingCalls, 0);
    final state = container.read(findingControllerProvider(key));
    expect(state.error?.message, contains('online'));
  });
}
