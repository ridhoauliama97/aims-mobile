import 'dart:io';

import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/models/audit_plan_draft.dart';
import 'package:aims_mobile/data/repositories/audit_plan_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

AuditPlanDraft planDraft() => AuditPlanDraft(
  auditProgramId: 'prg-1',
  title: 'DEMO - Audit Produksi Inject',
  objective: 'Memastikan proses produksi sesuai ISO 9001.',
  auditType: 'internal',
  organizationUnitId: 'unit-1',
  plannedStart: DateTime.utc(2026, 12, 21),
  plannedEnd: DateTime.utc(2026, 12, 25),
  leadAuditorUserId: 'user-audit-head',
  riskBasis: 'Risiko proses produksi tinggi.',
  processImportance: 'Proses inti produksi.',
  previousResultsSummary: 'Temuan sebelumnya sudah ditutup.',
  scopeBasis: 'Seluruh lini produksi inject.',
  changesAffectingQms: 'Perubahan jadwal shift.',
  auditCriteria: 'ISO 9001:2015 klausul 8.',
);

AuditScopeDraft scopeDraft() => const AuditScopeDraft(
  organizationUnitId: 'unit-1',
  isoStandardVersionId: 'iso-ver-1',
  description: 'Audit lini produksi inject dan dokumentasinya.',
);

AuditAuditorDraft auditorDraft() => const AuditAuditorDraft(
  userId: 'user-audit-head',
  employeeId: 'emp-audit-head',
  auditorRole: 'Lead Auditor',
  isLead: true,
  independenceConfirmed: true,
  independenceStatement: 'Tidak memiliki konflik kepentingan.',
  competenceBasis: 'Training auditor internal ISO 9001.',
);

AuditScheduleDraft scheduleDraft() => AuditScheduleDraft(
  scheduledStart: DateTime.utc(2026, 12, 21, 1),
  scheduledEnd: DateTime.utc(2026, 12, 21, 8),
  location: 'Ruang rapat produksi',
);

void main() {
  test('omits an empty schedule location from the request', () {
    final json = AuditScheduleDraft(
      scheduledStart: DateTime.utc(2026, 12, 21, 1),
      scheduledEnd: DateTime.utc(2026, 12, 21, 8),
      location: '   ',
    ).toJson();

    expect(json.containsKey('location'), isFalse);
  });

  late Directory dir;
  late AuditCache cache;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-audit-create');
    cache = AuditCache(LocalStore(dir));
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('creates a startable plan in order', () async {
    final api = FakeAuditPlanApi()..detailResult = detailFixture();
    final repository = AuditPlanRepository(api, cache);

    final detail = await repository.createStartable(
      planDraft(),
      scopes: [scopeDraft()],
      auditors: [auditorDraft()],
      schedule: scheduleDraft(),
    );

    expect(api.calls, [
      'create',
      'scope',
      'auditor',
      'schedule',
      'plan',
      'schedule',
      'detail',
    ]);
    expect(api.transitions, ['plan', 'schedule']);
    expect(api.lastPlanDraft!.plannedStart, DateTime.utc(2026, 12, 21));
    expect(api.lastScope!.isoStandardVersionId, 'iso-ver-1');
    expect(api.lastAuditor!.isLead, isTrue);
    expect(api.lastSchedule!.location, 'Ruang rapat produksi');
    expect(detail.id, 'p1');
    expect((await cache.loadPlan('p1'))!.id, 'p1');
  });

  test('keeps the created plan id when a child write fails', () async {
    final api = FakeAuditPlanApi()
      ..addAuditorError = const AppFailure(
        message: 'offline',
        isNetwork: true,
      );
    final repository = AuditPlanRepository(api, cache);

    await expectLater(
      repository.createStartable(
        planDraft(),
        scopes: [scopeDraft()],
        auditors: [auditorDraft()],
        schedule: scheduleDraft(),
      ),
      throwsA(
        isA<AuditPlanCreateFailure>()
            .having((failure) => failure.planId, 'planId', 'p1')
            .having((failure) => failure.step, 'step', 'auditor'),
      ),
    );
  });
}
