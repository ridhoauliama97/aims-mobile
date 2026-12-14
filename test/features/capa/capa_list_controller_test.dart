import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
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
}
