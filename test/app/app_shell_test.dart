import 'package:aims_mobile/app/app_shell.dart';
import 'package:aims_mobile/features/tutorial/tutorial_keys.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:showcaseview/showcaseview.dart';

void main() {
  testWidgets('switches branches and preserves state', (tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => AppShell(shell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (_, _) => const TextField(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/reports',
                  builder: (_, _) => const Text('laporan'),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (_, _) => const Text('profil'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppShell)),
    );
    final keys = container.read(tutorialKeysProvider);
    final showcase = ShowcaseView.get();
    expect(showcase.isTargetRendered(keys.beranda), isTrue);
    expect(showcase.isTargetRendered(keys.laporan), isTrue);
    expect(showcase.isTargetRendered(keys.profil), isTrue);

    await tester.enterText(find.byType(TextField), 'x');
    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('laporan'), findsOneWidget);

    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('x'), findsOneWidget);
  });
}
