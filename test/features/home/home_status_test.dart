import 'package:aims_mobile/data/models/mobile_module.dart';
import 'package:aims_mobile/features/home/home_status.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fixtures.dart';

void main() {
  test('maps statuses to buckets per module', () {
    expect(homeBucketFor(MobileModule.audit, 'completed'), HomeStatusBucket.done);
    expect(homeBucketFor(MobileModule.audit, 'in_progress'), HomeStatusBucket.active);
    expect(homeBucketFor(MobileModule.fiveS, 'score_calculation'), HomeStatusBucket.active);
    expect(homeBucketFor(MobileModule.p3, 'verification'), HomeStatusBucket.waiting);
    expect(homeBucketFor(MobileModule.capa, 'closed'), HomeStatusBucket.done);
    expect(homeBucketFor(MobileModule.capa, 'rejected'), HomeStatusBucket.active);
    expect(homeBucketFor(MobileModule.audit, 'planned'), HomeStatusBucket.other);
  });

  test('counts all tasks into buckets', () {
    final counts = countsFor([
      homeTaskFixture(module: MobileModule.audit, status: 'completed'),
      homeTaskFixture(module: MobileModule.p3, status: 'verification'),
      homeTaskFixture(module: MobileModule.audit, status: 'cancelled'),
    ]);
    expect(counts.done, 1);
    expect(counts.waiting, 1);
    expect(counts.other, 1);
    expect(counts.total, 3);
  });
}
