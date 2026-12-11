import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/p3_cache.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/repositories/p3_repository.dart';
import 'package:aims_mobile/data/models/p3_item.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory dir;
  late P3Cache cache;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-p3-repository');
    cache = P3Cache(LocalStore(dir));
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('caches list, schedule, assessment, and employees', () async {
    final api = FakeP3Api()
      ..firstPage = PageResult(
        items: [p3ScheduleSummaryFixture()],
        page: 1,
        pageSize: 50,
        total: 1,
      )
      ..detailResult = p3ScheduleDetailFixture()
      ..assessmentResult = p3AssessmentFixture()
      ..employeesResult = {'emp-leader': 'Budi'};
    final repository = P3Repository(api, cache);

    final page = await repository.fetchFirstPage('u1');
    expect(page.items.single.id, 's1');
    expect((await repository.cachedSchedules())!.total, 1);

    final detail = await repository.refreshSchedule('s1');
    expect(detail.canStart, isTrue);
    expect((await repository.cachedSchedule('s1'))!.id, 's1');

    final assessment = await repository.refreshAssessment('a1');
    expect(assessment.id, 'a1');
    expect((await repository.cachedAssessment('a1'))!.id, 'a1');

    expect((await repository.employees())['emp-leader'], 'Budi');
  });

  test('updates a cached item locally', () async {
    await cache.saveAssessment(p3AssessmentFixture());
    final repository = P3Repository(FakeP3Api(), cache);

    final updated = await repository.updateLocalItem(
      'a1',
      'i1',
      P3ItemUpdate.score(4),
    );

    expect(updated.items.first.score, 4);
    expect((await cache.loadAssessment('a1'))!.items.first.score, 4);
  });

  test('cacheAssessment saves without a network call', () async {
    final api = FakeP3Api();
    final repository = P3Repository(api, cache);

    await repository.cacheAssessment(
      p3AssessmentFixture().withStatus('submitted'),
    );

    expect((await cache.loadAssessment('a1'))!.status, 'submitted');
    expect(api.assessmentCalls, 0);
  });
}
