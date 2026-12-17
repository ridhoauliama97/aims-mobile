import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/models/admin.dart';
import 'package:aims_mobile/features/admin/admin_user_detail_screen.dart';
import 'package:aims_mobile/features/admin/admin_user_form_screen.dart';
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

Widget _scope({
  required Widget child,
  required FakeAdminApi api,
  required List<String> permissions,
}) => ProviderScope(
  overrides: [
    currentUserProfileProvider.overrideWithValue(
      profileWith(permissions: permissions),
    ),
    adminApiProvider.overrideWithValue(api),
  ],
  child: child,
);

void main() {
  testWidgets('user detail shows profile and hides update actions', (
    tester,
  ) async {
    _tall(tester);
    final api = FakeAdminApi()
      ..userDetails['u1'] = adminUserFixture(
        id: 'u1',
        username: 'manager.audit',
        displayName: 'Manager Audit',
        email: 'manager@example.com',
        roles: const [
          AdminRole(id: 'r1', code: 'AUDITOR', name: 'Auditor'),
          AdminRole(id: 'r2', code: 'AUDIT_MANAGER', name: 'Manager Audit'),
        ],
        employee: const AdminEmployee(
          id: 'e1',
          code: 'EMP-1',
          fullName: 'Manager Audit',
          positionTitle: 'Lead Auditor',
        ),
      );
    await tester.pumpWidget(
      _scope(
        api: api,
        permissions: const ['users:read'],
        child: const MaterialApp(home: AdminUserDetailScreen(userId: 'u1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Manager Audit'), findsWidgets);
    expect(find.text('manager@example.com'), findsOneWidget);
    expect(find.text('Auditor'), findsOneWidget);
    expect(find.text('EMP-1'), findsOneWidget);
    expect(find.text('Lead Auditor'), findsOneWidget);
    expect(find.text('Kata sandi'), findsNothing);
    expect(find.byKey(const Key('admin-user-edit')), findsNothing);
    expect(find.byKey(const Key('admin-user-reset-password')), findsNothing);
  });

  testWidgets('reset password dialog calls API and shows success', (
    tester,
  ) async {
    _tall(tester);
    final api = FakeAdminApi()
      ..userDetails['u1'] = adminUserFixture(id: 'u1');
    await tester.pumpWidget(
      _scope(
        api: api,
        permissions: const ['users:read', 'users:update'],
        child: const MaterialApp(home: AdminUserDetailScreen(userId: 'u1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admin-user-edit')), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-user-reset-password')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('admin-reset-password')),
      'newpassword1',
    );
    await tester.enterText(
      find.byKey(const Key('admin-reset-password-confirm')),
      'newpassword1',
    );
    await tester.tap(find.byKey(const Key('admin-reset-password-save')));
    await tester.pumpAndSettle();

    expect(api.resetPasswords, [
      (id: 'u1', newPassword: 'newpassword1'),
    ]);
    expect(
      find.text('Kata sandi pengguna berhasil diatur ulang.'),
      findsOneWidget,
    );
  });

  testWidgets('create user form validates then saves payload', (tester) async {
    _tall(tester);
    final api = FakeAdminApi();
    await _pushScreen(
      tester,
      screen: const AdminUserFormScreen(),
      api: api,
      permissions: const ['users:create'],
    );

    expect(find.text('Tambah Pengguna'), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-user-save')));
    await tester.pumpAndSettle();
    expect(find.text('Username wajib diisi.'), findsOneWidget);
    expect(find.text('Nama tampilan wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
    expect(api.createdUsers, isEmpty);

    await tester.enterText(
      find.byKey(const Key('admin-user-username')),
      'new.user',
    );
    await tester.enterText(
      find.byKey(const Key('admin-user-display-name')),
      'New User',
    );
    await tester.enterText(
      find.byKey(const Key('admin-user-email')),
      'new@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('admin-user-password')),
      'password123',
    );
    await tester.tap(find.byKey(const Key('admin-user-status-inactive')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-user-save')));
    await tester.pumpAndSettle();

    expect(api.createdUsers, [
      (
        username: 'new.user',
        displayName: 'New User',
        email: 'new@example.com',
        password: 'password123',
        status: 'inactive',
      ),
    ]);
    expect(find.text('buka'), findsOneWidget);
  });

  testWidgets('edit user form pre-fills and clears email', (tester) async {
    _tall(tester);
    final api = FakeAdminApi()
      ..userDetails['u1'] = adminUserFixture(
        id: 'u1',
        username: 'manager.audit',
        displayName: 'Manager Audit',
        email: 'old@example.com',
      );
    await _pushScreen(
      tester,
      screen: const AdminUserFormScreen(userId: 'u1'),
      api: api,
      permissions: const ['users:read', 'users:update'],
    );

    expect(find.text('Ubah Pengguna'), findsOneWidget);
    final displayNameField = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('admin-user-display-name')),
        matching: find.byType(EditableText),
      ),
    );
    expect(displayNameField.controller.text, 'Manager Audit');
    await tester.enterText(find.byKey(const Key('admin-user-email')), '');
    await tester.tap(find.byKey(const Key('admin-user-status-inactive')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-user-save')));
    await tester.pumpAndSettle();

    expect(api.updatedUsers, [
      (id: 'u1', displayName: 'Manager Audit', email: null, status: 'inactive'),
    ]);
    expect(find.text('buka'), findsOneWidget);
  });
}
