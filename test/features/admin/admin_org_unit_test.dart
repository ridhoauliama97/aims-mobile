import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/models/admin.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/features/admin/admin_org_unit_detail_screen.dart';
import 'package:aims_mobile/features/admin/admin_org_unit_form_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';
import 'fake_admin_api.dart';

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pushScreen(
  WidgetTester tester, {
  required Widget screen,
  required FakeAdminApi api,
  required List<String> permissions,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProfileProvider.overrideWithValue(
          profileWith(permissions: permissions),
        ),
        adminApiProvider.overrideWithValue(api),
        organizationUnitsProvider.overrideWith(
          (ref) async => {'p1': 'PT Contoh'},
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => screen)),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('org unit detail shows fields and hides edit for read-only', (
    tester,
  ) async {
    _tall(tester);
    final api = FakeAdminApi()
      ..unitDetails['ou1'] = adminUnitFixture(
        id: 'ou1',
        unitType: 'plant',
        code: 'UC-PL-1',
        name: 'Internal Audit',
        parentUnitId: 'p1',
        depth: 1,
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const ['organization_units:read']),
          ),
          adminApiProvider.overrideWithValue(api),
          organizationUnitsProvider.overrideWith(
            (ref) async => {'p1': 'PT Contoh'},
          ),
        ],
        child: const MaterialApp(
          home: AdminOrgUnitDetailScreen(unitId: 'ou1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Internal Audit'), findsOneWidget);
    expect(find.text('UC-PL-1'), findsOneWidget);
    expect(find.text('Pabrik'), findsOneWidget);
    expect(find.text('PT Contoh'), findsOneWidget);
    expect(find.text('Kedalaman'), findsOneWidget);
    expect(find.byKey(const Key('admin-unit-edit')), findsNothing);
  });

  testWidgets('create org unit shows only allowed parent types and validates', (
    tester,
  ) async {
    _tall(tester);
    final api = FakeAdminApi()
      ..unitsResult = PageResult<AdminOrgUnit>(
        items: [
          adminUnitFixture(
            id: 'c1',
            unitType: 'company',
            code: 'PT-1',
            name: 'PT Contoh',
            parentUnitId: null,
            depth: 0,
          ),
          adminUnitFixture(
            id: 'p1',
            unitType: 'plant',
            code: 'PL-1',
            name: 'Pabrik Satu',
            parentUnitId: 'c1',
          ),
          adminUnitFixture(
            id: 'p2',
            unitType: 'plant',
            code: 'PL-2',
            name: 'Pabrik Dua',
            parentUnitId: 'c1',
          ),
        ],
        page: 1,
        pageSize: 500,
        total: 3,
      );
    await _pushScreen(
      tester,
      screen: const AdminOrgUnitFormScreen(),
      api: api,
      permissions: const ['organization_units:create'],
    );

    expect(find.text('Tambah Unit Organisasi'), findsOneWidget);
    expect(find.text('Unit perusahaan tidak memiliki induk.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin-unit-type-division')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin-unit-parent')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('admin-unit-code')), 'DIV-1');
    await tester.enterText(find.byKey(const Key('admin-unit-name')), 'Divisi Baru');
    await tester.tap(find.byKey(const Key('admin-unit-save')));
    await tester.pumpAndSettle();
    expect(find.text('Unit induk wajib dipilih.'), findsOneWidget);
    expect(api.createdUnits, isEmpty);

    await tester.tap(find.byKey(const Key('admin-unit-parent')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pabrik Satu'), findsWidgets);
    expect(find.text('PT Contoh'), findsNothing);
    await tester.tap(find.textContaining('Pabrik Satu').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-unit-save')));
    await tester.pumpAndSettle();

    expect(api.createdUnits, [
      (
        unitType: 'division',
        parentUnitId: 'p1',
        code: 'DIV-1',
        name: 'Divisi Baru',
        isActive: true,
      ),
    ]);
    expect(find.text('buka'), findsOneWidget);
  });

  testWidgets('create company unit without parent', (tester) async {
    _tall(tester);
    final api = FakeAdminApi();
    await _pushScreen(
      tester,
      screen: const AdminOrgUnitFormScreen(),
      api: api,
      permissions: const ['organization_units:create'],
    );
    await tester.enterText(find.byKey(const Key('admin-unit-code')), 'PT-9');
    await tester.enterText(find.byKey(const Key('admin-unit-name')), 'PT Baru');
    await tester.tap(find.byKey(const Key('admin-unit-save')));
    await tester.pumpAndSettle();

    expect(api.createdUnits, [
      (
        unitType: 'company',
        parentUnitId: null,
        code: 'PT-9',
        name: 'PT Baru',
        isActive: true,
      ),
    ]);
  });

  testWidgets('edit org unit pre-fills and updates name/active', (
    tester,
  ) async {
    _tall(tester);
    final api = FakeAdminApi()
      ..unitDetails['ou1'] = adminUnitFixture(
        id: 'ou1',
        unitType: 'plant',
        code: 'PL-1',
        name: 'Produksi',
        parentUnitId: 'p1',
      )
      ..unitsResult = PageResult<AdminOrgUnit>(
        items: [
          adminUnitFixture(
            id: 'p1',
            unitType: 'company',
            code: 'PT-1',
            name: 'PT Contoh',
            parentUnitId: null,
            depth: 0,
          ),
          adminUnitFixture(id: 'ou1', name: 'Produksi', parentUnitId: 'p1'),
        ],
        page: 1,
        pageSize: 500,
        total: 2,
      );
    await _pushScreen(
      tester,
      screen: const AdminOrgUnitFormScreen(unitId: 'ou1'),
      api: api,
      permissions: const ['organization_units:read', 'organization_units:update'],
    );

    expect(find.text('Ubah Unit Organisasi'), findsOneWidget);
    expect(find.text('Pabrik'), findsOneWidget);
    expect(find.text('PL-1'), findsOneWidget);
    final nameField = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('admin-unit-name')),
        matching: find.byType(EditableText),
      ),
    );
    expect(nameField.controller.text, 'Produksi');

    await tester.enterText(
      find.byKey(const Key('admin-unit-name')),
      'Produksi Baru',
    );
    await tester.tap(find.byKey(const Key('admin-unit-active')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-unit-save')));
    await tester.pumpAndSettle();

    expect(api.updatedUnits, [
      (id: 'ou1', name: 'Produksi Baru', isActive: false),
    ]);
    expect(find.text('buka'), findsOneWidget);
  });
}
