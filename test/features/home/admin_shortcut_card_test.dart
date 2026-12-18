import 'package:aims_mobile/features/home/widgets/admin_shortcut_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void main() {
  testWidgets('shows admin shortcuts and opens requested admin tab', (
    tester,
  ) async {
    final admin = profileWith(
      roles: const ['SYSTEM_ADMIN'],
      permissions: const [
        'users:read',
        'organization_units:read',
        'findings:cancel',
        'reports:read',
      ],
    );
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(body: AdminShortcutCard(profile: admin)),
        ),
        GoRoute(
          path: '/admin',
          builder: (_, state) =>
              Text('admin:${state.uri.queryParameters['tab']}'),
        ),
        GoRoute(
          path: '/capa/bulk-actions',
          builder: (_, _) => const Text('bulk'),
        ),
        GoRoute(
          path: '/reports/executive',
          builder: (_, _) => const Text('executive'),
        ),
        GoRoute(path: '/reports/kpi', builder: (_, _) => const Text('kpi')),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admin-shortcut-card')), findsOneWidget);
    expect(find.byKey(const Key('admin-open-entry')), findsOneWidget);
    expect(find.byKey(const Key('admin-shortcut-users')), findsOneWidget);
    expect(find.byKey(const Key('admin-shortcut-units')), findsOneWidget);
    expect(find.byKey(const Key('admin-shortcut-bulk')), findsOneWidget);
    expect(find.byKey(const Key('admin-shortcut-executive')), findsOneWidget);
    expect(find.byKey(const Key('admin-shortcut-kpi')), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin-shortcut-units')));
    await tester.pumpAndSettle();
    expect(find.text('admin:units'), findsOneWidget);
  });

  testWidgets('hides card for non-admin and gates shortcuts by permission', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminShortcutCard(
            profile: profileWith(
              roles: const ['AUDITOR'],
              permissions: const ['users:read'],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin-shortcut-card')), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminShortcutCard(
            profile: profileWith(
              roles: const ['SYSTEM_ADMIN'],
              permissions: const ['users:read'],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin-shortcut-users')), findsOneWidget);
    expect(find.byKey(const Key('admin-shortcut-units')), findsNothing);
    expect(find.byKey(const Key('admin-shortcut-bulk')), findsNothing);
    expect(find.byKey(const Key('admin-shortcut-executive')), findsNothing);
    expect(find.byKey(const Key('admin-shortcut-kpi')), findsNothing);
  });
}
