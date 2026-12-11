import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/capa_cache.dart';
import 'package:aims_mobile/data/models/capa_detail.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/repositories/capa_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late CapaCache cache;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-capa-repository');
    cache = CapaCache(LocalStore(dir));
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('caches list and detail, and updates plan fields locally', () async {
    final api = FakeCapaApi()
      ..firstPage = PageResult(
        items: [capaSummaryFixture()],
        page: 1,
        pageSize: 50,
        total: 1,
      )
      ..detailResult = capaDetailFixture();
    final repository = CapaRepository(api, cache);

    final page = await repository.fetchFirstPage();
    expect(page.items.single.id, 'c1');
    expect((await repository.cachedList())!.total, 1);

    final detail = await repository.refreshDetail('c1');
    expect(detail.id, 'c1');
    expect((await repository.cachedDetail('c1'))!.id, 'c1');

    final updated = await repository.updateLocalFields(
      'c1',
      CapaFieldUpdate.description('Baru'),
    );
    expect(updated.description, 'Baru');
    expect((await cache.loadDetail('c1'))!.description, 'Baru');
  });

  test('merges a PATCH row into the cached detail without losing nested records', () async {
    await cache.saveDetail(capaDetailFixture(withRootCause: true));
    final api = FakeCapaApi()
      ..updateResult = capaSummaryFixture(
        status: 'root_cause_analysis',
        title: 'Baru',
      );
    final repository = CapaRepository(api, cache);

    final row = await repository.updateFields('c1', {'title': 'Baru'});
    final merged = (await cache.loadDetail('c1'))!.mergeSummary(row);

    expect(merged.title, 'Baru');
    expect(merged.rootCauses, isNotEmpty);
    expect(merged.finding?.findingNo, 'FND-1');
  });
}
