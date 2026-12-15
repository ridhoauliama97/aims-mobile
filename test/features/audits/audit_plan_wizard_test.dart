import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/format/date_format.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/data/models/audit_plan_draft.dart';
import 'package:aims_mobile/data/models/lookup_option.dart';
import 'package:aims_mobile/data/repositories/audit_plan_repository.dart';
import 'package:aims_mobile/data/repositories/lookup_repository.dart';
import 'package:aims_mobile/features/audits/audit_plan_draft_store.dart';
import 'package:aims_mobile/features/audits/audit_plan_wizard_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _MemoryAuditCache extends AuditCache {
  _MemoryAuditCache(super.store);

  AuditPlanDetail? _saved;

  @override
  Future<void> savePlan(AuditPlanDetail plan) async {
    _saved = plan;
  }

  @override
  Future<AuditPlanDetail?> loadPlan(String planId) async =>
      _saved?.id == planId ? _saved : null;
}

class _MemoryDraftStore extends AuditPlanDraftStore {
  _MemoryDraftStore([this.value]) : super(LocalStore(Directory('.')));

  AuditPlanDraftSnapshot? value;

  @override
  Future<AuditPlanDraftSnapshot?> load() async => value;

  @override
  Future<void> save(AuditPlanDraftSnapshot snapshot) async {
    value = snapshot;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

AuditPlanDraftSnapshot draftSnapshotFixture({
  int step = 2,
  String title = 'Draft audit',
}) => AuditPlanDraftSnapshot(
  step: step,
  title: title,
  objective: 'Memastikan proses produksi sesuai ISO 9001.',
  auditType: 'internal',
  riskBasis: 'Risiko proses produksi tinggi.',
  processImportance: 'Proses inti produksi.',
  previousResults: 'Temuan sebelumnya sudah ditutup.',
  scopeBasis: 'Seluruh lini produksi inject.',
  changesAffectingQms: 'Perubahan jadwal shift.',
  auditCriteria: 'ISO 9001:2015 klausul 8.',
  location: 'Ruang rapat',
  findingTitle: '',
  findingDescription: '',
  programme: const LookupOption(
    id: 'prg-1',
    label: 'DEMO-PRG-IA-2026 — Program Audit Internal 2026',
    raw: {'qms_profile_id': 'qms-1'},
  ),
  unit: const LookupOption(id: 'unit-1', label: 'Produksi Inject', raw: {}),
  lead: const LookupOption(
    id: 'user-head',
    label: 'demo.audit.head — Demo User - Kepala Audit',
    raw: {},
  ),
  isoVersionId: 'iso-ver-1',
  plannedStart: DateTime(2026, 12, 16),
  plannedEnd: DateTime(2026, 12, 20),
  scheduleStart: DateTime(2026, 12, 16, 8),
  scheduleEnd: DateTime(2026, 12, 16, 12),
  findingDueDate: null,
  auditors: const [
    AuditPlanDraftAuditor(
      draft: AuditAuditorDraft(
        userId: 'user-head',
        employeeId: 'emp-head',
        auditorRole: 'Auditor',
        isLead: true,
        independenceConfirmed: true,
        independenceStatement: 'Tidak memiliki konflik kepentingan dengan auditee.',
        competenceBasis: 'Training auditor internal dan pengalaman audit sebelumnya.',
      ),
      userLabel: 'demo.audit.head — Demo User - Kepala Audit',
      employeeLabel: 'NIP-1 — Demo Auditor Kepala',
    ),
  ],
  scopes: const [
    AuditPlanDraftScope(
      draft: AuditScopeDraft(
        organizationUnitId: 'unit-1',
        isoStandardVersionId: 'iso-ver-1',
        description: 'Lini produksi inject dan dokumentasinya.',
      ),
      unitLabel: 'Produksi Inject',
    ),
  ],
);

Future<FakeAuditPlanApi> pumpWizard(
  WidgetTester tester, {
  AuditPlanDraftStore? store,
}) async {
  final dir = Directory.systemTemp.createTempSync('aims-audit-wizard');
  addTearDown(() => dir.delete(recursive: true));
  final api = FakeAuditPlanApi()..detailResult = detailFixture();
  final lookups = FakeLookupApi()
    ..optionsResult['/audit-programs'] = const [
      LookupOption(
        id: 'prg-1',
        label: 'DEMO-PRG-IA-2026 — Program Audit Internal 2026',
        raw: {'qms_profile_id': 'qms-1'},
      ),
    ]
    ..optionsResult['/organization-units'] = const [
      LookupOption(id: 'unit-1', label: 'Produksi Inject', raw: {}),
    ]
    ..optionsResult['/users'] = const [
      LookupOption(
        id: 'user-head',
        label: 'demo.audit.head — Demo User - Kepala Audit',
        raw: {},
      ),
      LookupOption(
        id: 'user-member',
        label: 'demo.audit.member — Demo User - Anggota Audit Internal',
        raw: {},
      ),
    ]
    ..optionsResult['/employees'] = const [
      LookupOption(
        id: 'emp-head',
        label: 'NIP-1 — Demo Auditor Kepala',
        raw: {},
      ),
      LookupOption(
        id: 'emp-member',
        label: 'NIP-2 — Demo Auditor Anggota',
        raw: {},
      ),
    ]
    ..rawResult['qms-1'] = const {'iso_standard_version_id': 'iso-ver-1'};

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        auditPlanRepositoryProvider.overrideWithValue(
          AuditPlanRepository(api, _MemoryAuditCache(LocalStore(dir))),
        ),
        lookupRepositoryProvider.overrideWithValue(LookupRepository(lookups)),
        if (store != null) auditPlanDraftStoreProvider.overrideWithValue(store),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AuditPlanWizardScreen(),
                  ),
                ),
                child: const Text('Buka wizard'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka wizard'));
  await tester.pumpAndSettle();
  return api;
}

Future<void> pick(WidgetTester tester, String hint, String option) async {
  final target = find.text(hint);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option));
  await tester.pumpAndSettle();
}

Future<void> fill(WidgetTester tester, String key, String value) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.enterText(target, value);
}

Future<void> fillStepOne(WidgetTester tester) async {
  await pick(
    tester,
    'Pilih programme',
    'DEMO-PRG-IA-2026 — Program Audit Internal 2026',
  );
  await fill(tester, 'audit-title', 'DEMO - Audit Produksi Inject');
  await fill(
    tester,
    'audit-objective',
    'Memastikan proses produksi sesuai ISO 9001.',
  );
  await pick(tester, 'Pilih unit organisasi', 'Produksi Inject');
  await pick(
    tester,
    'Pilih lead auditor',
    'demo.audit.head — Demo User - Kepala Audit',
  );
  await fill(tester, 'audit-risk-basis', 'Risiko proses produksi tinggi.');
  await fill(tester, 'audit-process-importance', 'Proses inti produksi.');
  await fill(
    tester,
    'audit-previous-results',
    'Temuan sebelumnya sudah ditutup.',
  );
  await fill(
    tester,
    'audit-scope-basis',
    'Seluruh lini produksi inject.',
  );
  await fill(tester, 'audit-changes', 'Perubahan jadwal shift.');
  await fill(tester, 'audit-criteria', 'ISO 9001:2015 klausul 8.');
}

Future<void> addAuditor(
  WidgetTester tester,
  String user,
  String employee,
) async {
  await tester.ensureVisible(find.text('Tambah auditor'));
  await tester.tap(find.text('Tambah auditor'));
  await tester.pumpAndSettle();
  await pick(tester, 'Pilih pengguna', user);
  await pick(tester, 'Pilih employee', employee);
  await tester.ensureVisible(
    find.byKey(const Key('auditor-independence-confirm')),
  );
  await tester.tap(find.byKey(const Key('auditor-independence-confirm')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Tambah'));
  await tester.pumpAndSettle();
}

Future<void> addScope(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Tambah scope'));
  await tester.tap(find.text('Tambah scope'));
  await tester.pumpAndSettle();
  await pick(tester, 'Pilih unit scope', 'Produksi Inject');
  await tester.enterText(
    find.byKey(const Key('scope-description')),
    'Lini produksi inject dan dokumentasinya.',
  );
  await tester.tap(find.text('Tambah'));
  await tester.pumpAndSettle();
}

Future<void> tapAndSettle(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> reachStepThree(WidgetTester tester) async {
  await fillStepOne(tester);
  await tester.tap(find.text('Lanjut'));
  await tester.pumpAndSettle();

  await addAuditor(
    tester,
    'demo.audit.head — Demo User - Kepala Audit',
    'NIP-1 — Demo Auditor Kepala',
  );
  await addAuditor(
    tester,
    'demo.audit.member — Demo User - Anggota Audit Internal',
    'NIP-2 — Demo Auditor Anggota',
  );
  await addScope(tester);

  await tester.tap(find.text('Lanjut'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('requires the three steps and creates a startable plan', (
    tester,
  ) async {
    final api = await pumpWizard(tester);

    expect(find.text('01 / 03'), findsOneWidget);

    await tester.ensureVisible(find.text('Lanjut'));
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lengkapi:'), findsOneWidget);

    await reachStepThree(tester);
    expect(find.text('03 / 03'), findsOneWidget);

    await tapAndSettle(tester, 'Simpan');

    expect(api.createdPlans, 1);
    expect(api.scopes, hasLength(1));
    expect(api.auditors, hasLength(2));
    expect(api.transitions, ['plan', 'schedule']);
    expect((api.auditors.firstWhere((a) => a.isLead)).userId, 'user-head');
    expect(api.calls, [
      'create',
      'scope',
      'auditor',
      'auditor',
      'schedule',
      'plan',
      'schedule',
      'detail',
    ]);
  });

  testWidgets('a failed schedule step retries without a second plan', (
    tester,
  ) async {
    final api = await pumpWizard(tester);
    await reachStepThree(tester);
    api.failScheduleOnce = true;

    await tapAndSettle(tester, 'Simpan');

    expect(find.text('Jadwal gagal disimpan. Coba lagi.'), findsOneWidget);
    expect(api.createdPlans, 1);

    await tapAndSettle(tester, 'Coba lagi');

    expect(api.createdPlans, 1);
    expect(api.schedules, 1);
    expect(api.transitions, ['plan', 'schedule']);
  });

  testWidgets('attaches an optional finding to the plan draft', (tester) async {
    final api = await pumpWizard(tester);
    await reachStepThree(tester);
    await fill(tester, 'finding-title', 'Kebocoran line 2');
    await fill(
      tester,
      'finding-description',
      'Kebocoran berulang pada shift malam.',
    );

    await tapAndSettle(tester, 'Simpan');

    expect(api.lastPlanDraft?.finding?.title, 'Kebocoran line 2');
    expect(api.lastPlanDraft?.finding?.description, contains('berulang'));
  });

  testWidgets('a partial finding shows an error and creates no plan', (
    tester,
  ) async {
    final api = await pumpWizard(tester);
    await reachStepThree(tester);
    await fill(tester, 'finding-title', 'Hanya judul');

    await tapAndSettle(tester, 'Simpan');

    expect(
      find.textContaining('Lengkapi judul dan deskripsi temuan'),
      findsOneWidget,
    );
    expect(api.createdPlans, 0);
  });

  testWidgets('restores a saved draft and shows the banner', (tester) async {
    final store = _MemoryDraftStore(draftSnapshotFixture());
    await pumpWizard(tester, store: store);

    expect(find.text('Draft dipulihkan'), findsOneWidget);
    expect(find.text('02 / 03'), findsOneWidget);
    expect(find.textContaining('demo.audit.head'), findsOneWidget);
    expect(find.text('Produksi Inject'), findsOneWidget);

    await tapAndSettle(tester, 'Kembali');
    expect(find.text('01 / 03'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('audit-title')))
          .controller!
          .text,
      'Draft audit',
    );
  });

  testWidgets('discard clears the store and resets the form', (tester) async {
    final store = _MemoryDraftStore(draftSnapshotFixture());
    await pumpWizard(tester, store: store);

    await tapAndSettle(tester, 'Buang draft');

    expect(await store.load(), isNull);
    expect(find.text('01 / 03'), findsOneWidget);
    expect(find.text('Draft dipulihkan'), findsNothing);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('audit-title')))
          .controller!
          .text,
      isEmpty,
    );
  });

  testWidgets('autosaves the draft after the debounce', (tester) async {
    final store = _MemoryDraftStore();
    await pumpWizard(tester, store: store);

    await tester.enterText(find.byKey(const Key('audit-title')), 'Judul draft');
    await tester.pump(const Duration(milliseconds: 600));

    expect((await store.load())?.title, 'Judul draft');
  });

  testWidgets('autosaves a planned date change without text edits', (
    tester,
  ) async {
    final store = _MemoryDraftStore();
    await pumpWizard(tester, store: store);
    final defaultStart = DateTime.now().add(const Duration(days: 1));
    final defaultDay = DateTime(
      defaultStart.year,
      defaultStart.month,
      defaultStart.day,
    );
    final targetDay = defaultDay.day == 20 ? 21 : 20;
    final label = formatDate(defaultDay);

    await tester.ensureVisible(find.text(label).first);
    await tester.tap(find.text(label).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('$targetDay').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));

    final loaded = await store.load();
    expect(loaded, isNotNull);
    expect(loaded?.plannedStart.day, targetDay);
  });

  testWidgets('successful create clears the saved draft', (tester) async {
    final store = _MemoryDraftStore();
    final api = await pumpWizard(tester, store: store);
    await reachStepThree(tester);
    await tester.pump(const Duration(milliseconds: 600));
    expect(await store.load(), isNotNull);

    await tapAndSettle(tester, 'Simpan');

    expect(api.createdPlans, 1);
    expect(await store.load(), isNull);
  });

  testWidgets('failed submit keeps the saved draft', (tester) async {
    final store = _MemoryDraftStore();
    final api = await pumpWizard(tester, store: store);
    await reachStepThree(tester);
    await tester.pump(const Duration(milliseconds: 600));
    expect(await store.load(), isNotNull);
    api.failScheduleOnce = true;

    await tapAndSettle(tester, 'Simpan');

    expect(find.text('Jadwal gagal disimpan. Coba lagi.'), findsOneWidget);
    expect(await store.load(), isNotNull);
  });
}
