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
}
