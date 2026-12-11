import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/five_s_cache.dart';
import 'package:aims_mobile/data/models/five_s_item.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/repositories/five_s_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-5s-repo');
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('loads cached schedules before the network', () async {
    final cache = FiveSCache(LocalStore(dir));
    await cache.saveSchedules(
      PageResult(
        items: [fiveSScheduleSummaryFixture()],
        page: 1,
        pageSize: 50,
        total: 1,
      ),
      append: false,
    );
    final repo = FiveSRepository(FakeFiveSApi(), cache);

    final page = await repo.cachedSchedules();
    expect(page!.items.single.id, 's1');
  });

  test('updates an item in the cached assessment', () async {
    final cache = FiveSCache(LocalStore(dir));
    await cache.saveAssessment(fiveSAssessmentFixture());
    final repo = FiveSRepository(FakeFiveSApi(), cache);

    final updated = await repo.updateLocalItem(
      'ae1',
      'i1',
      FiveSItemUpdate.remarks('Baru'),
    );
    expect(updated.items.first.remarks, 'Baru');
    expect((await cache.loadAssessment('ae1'))!.items.first.remarks, 'Baru');
  });
}
