import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/models/mobile_module.dart';
import 'package:aims_mobile/data/repositories/home_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('keeps a failed module isolated and maps the others', () async {
    final api = FakeHomeApi()
      ..auditRows = [
        {
          'id': 'a1',
          'plan_no': 'AP-1',
          'title': 'Audit',
          'status': 'submitted',
          'updated_at': '2026-12-11T02:50:27Z',
        },
      ]
      ..fiveSError = const AppFailure(message: 'down');
    final snapshots = await HomeRepository(api).fetch(
      [MobileModule.audit, MobileModule.fiveS],
      'u1',
    );
    expect(snapshots[0].tasks.single.code, 'AP-1');
    expect(snapshots[1].error!.message, 'down');
  });

  test('passes the assessor id to 5S and P3 queries', () async {
    final api = FakeHomeApi();
    await HomeRepository(api).fetch(
      [MobileModule.fiveS, MobileModule.p3],
      'u9',
    );
    expect(api.lastFiveSUserId, 'u9');
    expect(api.lastP3UserId, 'u9');
    expect(api.lastAuditMine, isNull);
  });

  test('managers and coordinators fetch the whole module', () async {
    final api = FakeHomeApi();
    await HomeRepository(api).fetch(
      [MobileModule.audit, MobileModule.fiveS, MobileModule.p3],
      'u9',
      allAudit: true,
      allFiveS: true,
      allP3: true,
    );
    expect(api.lastAuditMine, isFalse);
    expect(api.lastFiveSUserId, isNull);
    expect(api.lastP3UserId, isNull);
  });
}
