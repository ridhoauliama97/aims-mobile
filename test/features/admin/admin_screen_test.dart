import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/models/admin.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/features/admin/admin_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';
import 'fake_admin_api.dart';

void main() {
  testWidgets('shows denial without admin read permission', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const []),
          ),
        ],
        child: const MaterialApp(home: AdminScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Akun Anda belum memiliki akses administrasi.'),
      findsOneWidget,
    );
  });

  testWidgets('shows only the permitted tab and hides write actions', (
    tester,
  ) async {
    final api = FakeAdminApi()
      ..usersResult = PageResult<AdminUser>(
        items: [
          adminUserFixture(
            id: 'u1',
            username: 'demo.audit.manager',
            displayName: 'Manager Audit',
          ),
        ],
        page: 1,
        pageSize: 500,
        total: 1,
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const ['users:read']),
          ),
          adminApiProvider.overrideWithValue(api),
        ],
        child: const MaterialApp(home: AdminScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Administrasi'), findsOneWidget);
    expect(find.text('Pengguna'), findsOneWidget);
    expect(find.text('Unit Organisasi'), findsNothing);
    expect(find.text('Manager Audit'), findsOneWidget);
    expect(find.byKey(const Key('admin-user-add')), findsNothing);
    expect(api.userListCalls.single, (q: null, status: null));
  });

  testWidgets('lists org units and passes search query', (tester) async {
    final api = FakeAdminApi()
      ..unitsResult = PageResult<AdminOrgUnit>(
        items: [
          adminUnitFixture(
            id: 'ou1',
            code: 'UC-PL-1',
            name: 'Internal Audit',
          ),
          adminUnitFixture(
            id: 'ou2',
            code: 'GSU-PL-1',
            name: 'Produksi Inject',
            unitType: 'plant',
          ),
        ],
        page: 1,
        pageSize: 500,
        total: 2,
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const ['organization_units:read']),
          ),
          adminApiProvider.overrideWithValue(api),
        ],
        child: const MaterialApp(home: AdminScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unit Organisasi'), findsOneWidget);
    expect(find.text('Pengguna'), findsNothing);
    expect(find.text('Internal Audit'), findsOneWidget);
    expect(find.textContaining('Pabrik · GSU-PL-1'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('admin-unit-search')), 'prod');
    await tester.tap(find.byKey(const Key('admin-unit-search-submit')));
    await tester.pumpAndSettle();
    expect(api.unitListCalls, ['', 'prod']);
  });

  testWidgets('shows both tabs, add buttons and status filter calls', (
    tester,
  ) async {
    final api = FakeAdminApi();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              permissions: const [
                'users:read',
                'users:create',
                'organization_units:read',
              ],
            ),
          ),
          adminApiProvider.overrideWithValue(api),
        ],
        child: const MaterialApp(home: AdminScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admin-user-add')), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-user-status-inactive')));
    await tester.pumpAndSettle();
    expect(api.userListCalls.last, (q: null, status: 'inactive'));

    await tester.enterText(find.byKey(const Key('admin-user-search')), 'demo');
    await tester.tap(find.byKey(const Key('admin-user-search-submit')));
    await tester.pumpAndSettle();
    expect(api.userListCalls.last, (q: 'demo', status: 'inactive'));

    await tester.tap(find.text('Unit Organisasi'));
    await tester.pumpAndSettle();
    expect(find.text('Produksi'), findsOneWidget);
    expect(find.byKey(const Key('admin-unit-add')), findsNothing);
  });

  testWidgets('shows summary metrics and compacts long role lists', (
    tester,
  ) async {
    final api = FakeAdminApi()
      ..usersResult = PageResult<AdminUser>(
        items: [
          adminUserFixture(
            id: 'u1',
            displayName: 'Super Admin',
            roles: const [
              AdminRole(id: 'r1', code: 'SYSTEM_ADMIN', name: 'System Admin'),
              AdminRole(id: 'r2', code: 'AUDITOR', name: 'Auditor'),
              AdminRole(id: 'r3', code: 'DOC_CONTROLLER', name: 'Doc Control'),
              AdminRole(id: 'r4', code: 'KPI_OWNER', name: 'KPI Owner'),
              AdminRole(id: 'r5', code: 'P3_LEADER', name: 'P3 Leader'),
            ],
          ),
        ],
        page: 1,
        pageSize: 500,
        total: 49,
      )
      ..unitsResult = PageResult<AdminOrgUnit>(
        items: [
          adminUnitFixture(
            id: 'c1',
            unitType: 'company',
            name: 'PT Contoh',
            parentUnitId: null,
            depth: 0,
          ),
          adminUnitFixture(id: 'p1', unitType: 'plant', name: 'Pabrik Satu'),
          adminUnitFixture(id: 'p2', unitType: 'plant', name: 'Pabrik Dua'),
          adminUnitFixture(
            id: 'a1',
            unitType: 'area',
            name: 'Area Satu',
            parentUnitId: 'c1',
            depth: 1,
            isActive: false,
          ),
          adminUnitFixture(
            id: 's1',
            unitType: 'section',
            name: 'Bagian Satu',
            parentUnitId: 'c1',
            depth: 1,
            isActive: false,
          ),
        ],
        page: 1,
        pageSize: 500,
        total: 5,
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              permissions: const ['users:read', 'organization_units:read'],
            ),
          ),
          adminApiProvider.overrideWithValue(api),
        ],
        child: const MaterialApp(home: AdminScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total pengguna'), findsOneWidget);
    expect(find.text('Total unit'), findsOneWidget);
    expect(find.text('Unit aktif'), findsOneWidget);
    expect(find.text('Tipe unit'), findsOneWidget);
    expect(find.text('49'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('System Admin'), findsOneWidget);
    expect(find.text('Auditor'), findsOneWidget);
    expect(find.text('Doc Control'), findsNothing);
    expect(find.text('+3 peran'), findsOneWidget);
  });

  testWidgets('org units show tree, collapse and type filter', (
    tester,
  ) async {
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
            depth: 1,
          ),
          adminUnitFixture(
            id: 'a1',
            unitType: 'area',
            code: 'AR-1',
            name: 'Area Satu',
            parentUnitId: 'p1',
            depth: 2,
          ),
          adminUnitFixture(
            id: 'p2',
            unitType: 'plant',
            code: 'PL-2',
            name: 'Pabrik Dua',
            parentUnitId: 'c1',
            depth: 1,
          ),
        ],
        page: 1,
        pageSize: 500,
        total: 4,
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              permissions: const ['users:read', 'organization_units:read'],
            ),
          ),
          adminApiProvider.overrideWithValue(api),
        ],
        child: const MaterialApp(home: AdminScreen(initialTab: 'units')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admin-unit-c1')), findsOneWidget);
    expect(find.byKey(const Key('admin-user-u1')), findsNothing);
    expect(find.text('Area Satu'), findsOneWidget);
    expect(find.byKey(const Key('admin-unit-toggle-c1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin-unit-toggle-c1')));
    await tester.pumpAndSettle();
    expect(find.text('Pabrik Satu'), findsNothing);
    expect(find.text('Area Satu'), findsNothing);
    await tester.tap(find.byKey(const Key('admin-unit-toggle-c1')));
    await tester.pumpAndSettle();
    expect(find.text('Pabrik Satu'), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin-unit-filter-plant')));
    await tester.pumpAndSettle();
    expect(find.text('Pabrik Satu'), findsOneWidget);
    expect(find.text('Pabrik Dua'), findsOneWidget);
    expect(find.text('PT Contoh'), findsNothing);
    expect(find.text('Area Satu'), findsNothing);
    expect(find.text('2 unit'), findsOneWidget);
  });
}
