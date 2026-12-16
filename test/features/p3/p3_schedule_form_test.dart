import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/p3_cache.dart';
import 'package:aims_mobile/data/models/lookup_option.dart';
import 'package:aims_mobile/data/models/p3_schedule.dart';
import 'package:aims_mobile/data/repositories/lookup_repository.dart';
import 'package:aims_mobile/data/repositories/p3_repository.dart';
import 'package:aims_mobile/features/p3/p3_schedule_form_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

const completeLsw = LeaderStandardWorkRef(
  id: 'lsw-1',
  code: 'DEMO-LSW-P3',
  name: 'Pemimpin Shift Produksi',
  employeeId: 'emp-leader',
  organizationUnitId: 'unit-1',
  qmsProfileId: 'qms-1',
  qmsOperationalControlId: 'ctl-1',
  teachingObjective: 'Standar shift dipahami.',
  successCriteria: 'Semua item standar terpenuhi.',
  evidenceExpectation: 'Checklist shift.',
);

const incompleteLsw = LeaderStandardWorkRef(
  id: 'lsw-2',
  code: 'DEMO-LSW-P3',
  name: 'Pemimpin Shift Produksi',
  employeeId: 'emp-leader',
  organizationUnitId: 'unit-1',
  teachingObjective: 'Standar shift dipahami.',
  successCriteria: 'Semua item standar terpenuhi.',
  evidenceExpectation: 'Checklist shift.',
);

Map<String, dynamic> _templateDetail({int incomplete = 0}) => {
  'selected_version': {
    'status': 'published',
    'criteria': [
      {
        'acceptance_criteria': 'Sesuai standar',
        'evidence_required': true,
        'evidence_guidance': 'Foto bukti',
      },
      if (incomplete > 0)
        {
          'acceptance_criteria': '',
          'evidence_required': true,
          'evidence_guidance': '',
        },
    ],
  },
};

Future<FakeP3Api> pumpP3Form(
  WidgetTester tester, {
  required LeaderStandardWorkRef lsw,
  Map<String, dynamic>? templateDetail,
}) async {
  final dir = Directory.systemTemp.createTempSync('aims-p3-form');
  addTearDown(() => dir.delete(recursive: true));
  final api = FakeP3Api()..lswResult = lsw;
  final lookups = FakeLookupApi()
    ..rawResult['tpl-1'] = templateDetail ?? _templateDetail()
    ..optionsResult['/leader-standard-work'] = [
      LookupOption(
        id: lsw.id,
        label: '${lsw.code} — ${lsw.name}',
        raw: const {},
      ),
    ]
    ..optionsResult['/p3-templates'] = const [
      LookupOption(
        id: 'tpl-1',
        label: 'P3-MOBILE-772F1E — P3 Mobile',
        raw: {
          'id': 'tpl-1',
          'code': 'P3-MOBILE-772F1E',
          'name': 'P3 Mobile',
          'current_version_id': 'ver-1',
        },
      ),
    ]
    ..optionsResult['/users'] = const [
      LookupOption(
        id: 'user-p3',
        label: 'demo.p3.assessor — Demo User - Assessor P3',
        raw: {},
      ),
    ];

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        p3RepositoryProvider.overrideWithValue(
          P3Repository(api, P3Cache(LocalStore(dir))),
        ),
        lookupRepositoryProvider.overrideWithValue(LookupRepository(lookups)),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const P3ScheduleFormScreen(),
                  ),
                ),
                child: const Text('Buka form'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka form'));
  await tester.pumpAndSettle();
  return api;
}

Future<void> selectLsw(WidgetTester tester) async {
  await tester.tap(find.text('Pilih Leader Standard Work'));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('DEMO-LSW-P3'));
  await tester.pumpAndSettle();
}

Future<void> selectTemplate(WidgetTester tester) async {
  await tester.tap(find.text('Pilih template P3'));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('P3-MOBILE-772F1E'));
  await tester.pumpAndSettle();
}

Future<void> selectAssessor(WidgetTester tester) async {
  await tester.tap(find.text('Pilih assessor'));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('demo.p3.assessor'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('derives QMS from the LSW and creates then schedules', (
    tester,
  ) async {
    final api = await pumpP3Form(tester, lsw: completeLsw);

    await selectLsw(tester);
    await selectTemplate(tester);
    await selectAssessor(tester);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(api.lastDraft!.leaderEmployeeId, 'emp-leader');
    expect(api.lastDraft!.leaderStandardWorkId, 'lsw-1');
    expect(api.lastDraft!.templateVersionId, 'ver-1');
    expect(api.lastDraft!.qmsProfileId, 'qms-1');
    expect(api.lastDraft!.qmsOperationalControlId, 'ctl-1');
    expect(api.createCalls, 1);
    expect(api.scheduleCalls, 1);
  });

  testWidgets('blocks an LSW without QMS context', (tester) async {
    final api = await pumpP3Form(tester, lsw: incompleteLsw);

    await selectLsw(tester);

    expect(
      find.text('Leader Standard Work belum memiliki konteks QMS lengkap.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(api.createCalls, 0);
    expect(api.scheduleCalls, 0);
  });

  testWidgets('blocks a template with incomplete criteria', (tester) async {
    final api = await pumpP3Form(
      tester,
      lsw: completeLsw,
      templateDetail: _templateDetail(incomplete: 1),
    );

    await selectLsw(tester);
    await selectTemplate(tester);
    await selectAssessor(tester);

    expect(
      find.textContaining('kriteria template belum memiliki'),
      findsOneWidget,
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(api.createCalls, 0);
    expect(api.scheduleCalls, 0);
  });

  testWidgets('retries scheduling without creating a second schedule', (
    tester,
  ) async {
    final api = (await pumpP3Form(tester, lsw: completeLsw))
      ..scheduleError = const AppFailure(message: 'Jaringan putus');

    await selectLsw(tester);
    await selectTemplate(tester);
    await selectAssessor(tester);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(api.createCalls, 1);
    expect(api.scheduleCalls, 1);
    expect(find.text('Jadwalkan Ulang'), findsOneWidget);

    api.scheduleError = null;
    await tester.tap(find.text('Jadwalkan Ulang'));
    await tester.pumpAndSettle();

    expect(api.createCalls, 1);
    expect(api.scheduleCalls, 2);
    expect(find.text('Buka form'), findsOneWidget);
  });
}
