import 'dart:async';
import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/capa_cache.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/repositories/capa_repository.dart';
import 'package:aims_mobile/features/capa/capa_list_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-capa-list');
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('groups CAPA statuses into tabs', () {
    expect(
      filterCapaActive([capaSummaryFixture(status: 'open')]),
      hasLength(1),
    );
    expect(
      filterCapaActive([capaSummaryFixture(status: 'rejected')]),
      hasLength(1),
    );
    expect(
      filterCapaVerification([
        capaSummaryFixture(status: 'submitted_for_verification'),
      ]),
      hasLength(1),
    );
    expect(
      filterCapaVerification([capaSummaryFixture(status: 'verification')]),
      hasLength(1),
    );
    expect(
      filterCapaDone([capaSummaryFixture(status: 'closed')]),
      hasLength(1),
    );
    expect(
      filterCapaDone([capaSummaryFixture(status: 'cancelled')]),
      hasLength(1),
    );
    expect(filterCapaDone([capaSummaryFixture(status: 'open')]), isEmpty);
  });

  test('uses the cache first and refreshes', () async {
    final cache = CapaCache(LocalStore(dir));
    await cache.saveList(
      PageResult(
        items: [capaSummaryFixture(status: 'open')],
        page: 1,
        pageSize: 50,
        total: 1,
      ),
      append: false,
    );
    final api = FakeCapaApi()
      ..firstPage = PageResult(
        items: [capaSummaryFixture(status: 'closed')],
        page: 1,
        pageSize: 50,
        total: 1,
      );
    final container = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
      ],
    );
    addTearDown(container.dispose);

    final state = await container.read(capaListControllerProvider.future);
    expect(state.items.single.status, 'open');
    await container.read(capaListControllerProvider.notifier).refresh();
    expect(
      container.read(capaListControllerProvider).value!.items.single.status,
      'closed',
    );
  });

  test('loads page 2 and appends distinct rows', () async {
    final cache = CapaCache(LocalStore(dir));
    final api = FakeCapaApi()
      ..firstPage = PageResult(
        items: [capaSummaryFixture()],
        page: 1,
        pageSize: 50,
        total: 2,
      )
      ..nextPage = PageResult(
        items: [capaSummaryFixture(id: 'c2')],
        page: 2,
        pageSize: 50,
        total: 2,
      );
    final container = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
      ],
    );
    addTearDown(container.dispose);

    await container.read(capaListControllerProvider.future);
    await container.read(capaListControllerProvider.notifier).loadMore();
    expect(
      container.read(capaListControllerProvider).value!.items,
      hasLength(2),
    );
  });

  test('selecting a source refetches with that source', () async {
    final cache = CapaCache(LocalStore(dir));
    final api = FakeCapaApi();
    final container = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
      ],
    );
    addTearDown(container.dispose);

    await container.read(capaListControllerProvider.future);
    await container
        .read(capaListControllerProvider.notifier)
        .setSource('audit');

    expect(api.lastSourceModule, 'audit');
    expect(
      container.read(capaListControllerProvider).value!.sourceModule,
      'audit',
    );
  });

  test('a failed source switch keeps the previous source and rows', () async {
    final cache = CapaCache(LocalStore(dir));
    final api = FakeCapaApi()
      ..firstPage = PageResult(
        items: [capaSummaryFixture(id: 'manual-1')],
        page: 1,
        pageSize: 50,
        total: 1,
      );
    final container = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
      ],
    );
    addTearDown(container.dispose);

    await container.read(capaListControllerProvider.future);
    api.error = const AppFailure(message: 'offline');
    await container
        .read(capaListControllerProvider.notifier)
        .setSource('audit');

    final state = container.read(capaListControllerProvider).value!;
    expect(state.sourceModule, isNull);
    expect(state.items.single.id, 'manual-1');
    expect(state.refreshError?.message, 'offline');
  });

  test('the latest source selection wins when fetches overlap', () async {
    final cache = CapaCache(LocalStore(dir));
    final auditGate = Completer<void>();
    final p3Gate = Completer<void>();
    final api = FakeCapaApi()
      ..listGates['audit'] = auditGate
      ..listGates['p3'] = p3Gate
      ..pagesBySource['audit'] = PageResult(
        items: [capaSummaryFixture(id: 'audit-1', sourceModule: 'audit')],
        page: 1,
        pageSize: 50,
        total: 1,
      )
      ..pagesBySource['p3'] = PageResult(
        items: [capaSummaryFixture(id: 'p3-1', sourceModule: 'p3')],
        page: 1,
        pageSize: 50,
        total: 1,
      );
    final container = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
      ],
    );
    addTearDown(container.dispose);

    await container.read(capaListControllerProvider.future);
    final controller = container.read(capaListControllerProvider.notifier);
    final auditFuture = controller.setSource('audit');
    final p3Future = controller.setSource('p3');
    p3Gate.complete();
    await p3Future;
    auditGate.complete();
    await auditFuture;

    final state = container.read(capaListControllerProvider).value!;
    expect(state.sourceModule, 'p3');
    expect(state.items.single.id, 'p3-1');
  });

  test('a source selected after an initial failure is fetched', () async {
    final cache = CapaCache(LocalStore(dir));
    final api = FakeCapaApi()..error = const AppFailure(message: 'down');
    final container = ProviderContainer(
      overrides: [
        capaRepositoryProvider.overrideWithValue(CapaRepository(api, cache)),
      ],
    );
    addTearDown(container.dispose);
    final failed = Completer<void>();
    final loaded = Completer<CapaListState>();
    final subscription = container.listen(
      capaListControllerProvider,
      (_, next) {
        if (next.hasError && !failed.isCompleted) {
          failed.complete();
        }
        final value = next.value;
        if (value != null &&
            value.sourceModule == 'audit' &&
            !loaded.isCompleted) {
          loaded.complete(value);
        }
      },
    );
    addTearDown(subscription.close);

    await failed.future.timeout(const Duration(seconds: 2));
    api.error = null;
    await container
        .read(capaListControllerProvider.notifier)
        .setSource('audit');
    final state = await loaded.future.timeout(const Duration(seconds: 2));

    expect(state.sourceModule, 'audit');
    expect(api.lastSourceModule, 'audit');
  });
}
