import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/five_s_cache.dart';
import 'package:aims_mobile/data/models/lookup_option.dart';
import 'package:aims_mobile/data/repositories/five_s_repository.dart';
import 'package:aims_mobile/data/repositories/lookup_repository.dart';
import 'package:aims_mobile/features/five_s/five_s_schedule_form_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

Map<String, dynamic> _templateDetail() => {
  'selected_version': {
    'status': 'published',
    'criteria': [
      {
        'acceptance_criteria': 'Sesuai standar',
        'evidence_required': true,
        'evidence_guidance': 'Foto bukti',
      },
    ],
  },
};

Map<String, dynamic> _areaRaw() => {
  'qms_profile_id': 'qms-1',
  'qms_operational_control_id': 'ctl-1',
  'owner_employee_id': 'emp-owner',
  'assessment_objective': 'Menjaga area tetap tertata.',
  'success_criteria': 'Skor minimal 4.',
  'evidence_expectation': 'Foto sebelum sesudah.',
  'five_s_template_id': 'tpl-5s',
};

Future<FakeFiveSApi> pumpForm(
  WidgetTester tester, {
  Map<String, dynamic>? areaRaw,
}) async {
  final dir = Directory.systemTemp.createTempSync('aims-5s-form');
  addTearDown(() => dir.delete(recursive: true));
  final api = FakeFiveSApi();
  final lookups = FakeLookupApi()
    ..rawResult['area-1'] = areaRaw ?? _areaRaw()
    ..rawResult['tpl-5s'] = _templateDetail()
    ..optionsResult['/five-s-areas'] = const [
      LookupOption(
        id: 'area-1',
        label: 'AREA-5S-UJI — Area Produksi A',
        raw: {},
      ),
    ]
    ..optionsResult['/users'] = const [
      LookupOption(
        id: 'user-5s',
        label: 'demo.5s.assessor — Demo User - Assessor 5S',
        raw: {},
      ),
    ];

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fiveSRepositoryProvider.overrideWithValue(
          FiveSRepository(api, FiveSCache(LocalStore(dir))),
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
                    builder: (_) => const FiveSScheduleFormScreen(),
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

Future<void> selectArea(WidgetTester tester) async {
  await tester.tap(find.text('Pilih area'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('AREA-5S-UJI — Area Produksi A'));
  await tester.pumpAndSettle();
}

Future<void> selectAssessor(WidgetTester tester) async {
  await tester.tap(find.text('Pilih assessor'));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('demo.5s.assessor'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('validates the area and creates then schedules', (tester) async {
    final api = await pumpForm(tester);

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Area wajib dipilih'), findsOneWidget);

    await selectArea(tester);
    await selectAssessor(tester);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(api.createCalls, 1);
    expect(api.scheduleCalls, 1);
    expect(api.lastDraft!.areaId, 'area-1');
    expect(api.lastDraft!.assessorUserId, 'user-5s');
    expect(find.text('Buka form'), findsOneWidget);
  });

  testWidgets('keeps the form open when create fails', (tester) async {
    final api = await pumpForm(tester);
    api.createError = const AppFailure(message: 'Server menolak jadwal.');

    await selectArea(tester);
    await selectAssessor(tester);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(api.createCalls, 1);
    expect(api.scheduleCalls, 0);
    expect(find.text('Server menolak jadwal.'), findsOneWidget);
    expect(find.text('Jadwal 5S baru'), findsOneWidget);
  });

  testWidgets('blocks an area without complete QMS defaults', (tester) async {
    final api = await pumpForm(
      tester,
      areaRaw: {..._areaRaw(), 'assessment_objective': ''},
    );

    await selectArea(tester);
    await selectAssessor(tester);

    expect(find.text('Area belum memiliki konteks QMS lengkap.'), findsOneWidget);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(api.createCalls, 0);
    expect(api.scheduleCalls, 0);
  });

  testWidgets('retries scheduling without creating a second schedule', (
    tester,
  ) async {
    final api = (await pumpForm(tester))
      ..scheduleError = const AppFailure(message: 'Jaringan putus');

    await selectArea(tester);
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
