import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/models/home_dashboard.dart';
import 'package:aims_mobile/features/home/home_providers.dart';
import 'package:aims_mobile/features/home/module_access.dart';
import 'package:aims_mobile/features/home/widgets/home_header.dart';
import 'package:aims_mobile/features/home/widgets/home_status_chart.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/tutorial_host.dart';
import '../../support/fixtures.dart';

Future<void> pumpHeader(
  WidgetTester tester, {
  required List<HomeModuleSnapshot> snapshots,
  List<MobileModule> modules = const [MobileModule.audit],
  DateTime? now,
  Object? error,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionControllerProvider.overrideWith(FakeSessionController.new),
        accessibleModulesProvider.overrideWithValue(modules),
        homeDashboardProvider.overrideWith((ref) async {
          if (error != null) {
            throw error;
          }
          return snapshots;
        }),
      ],
      child: MaterialApp(
        home: TutorialHost(
          child: Scaffold(
            body: SingleChildScrollView(
              child: HomeHeader(now: now ?? DateTime(2026, 12, 13)),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the chart rows, legend, and the last task', (
    tester,
  ) async {
    final snapshots = [
      homeSnapshotFixture(
        module: MobileModule.audit,
        tasks: [
          homeTaskFixture(
            module: MobileModule.audit,
            status: 'completed',
            title: 'Audit Selesai',
          ),
          homeTaskFixture(
            module: MobileModule.audit,
            status: 'submitted',
            title: 'Audit Diajukan',
            updatedAt: DateTime(2026, 12, 11, 9, 50),
          ),
        ],
      ),
    ];

    await pumpHeader(tester, snapshots: snapshots);

    expect(find.text('Status pekerjaan'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Berjalan'), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.text('Audit Diajukan'), findsOneWidget);
    expect(find.textContaining('Jumat, 11 Des'), findsOneWidget);

    final bars = tester.renderObjectList<RenderBox>(
      find.descendant(
        of: find.byType(HomeStatusChart),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(bars, isNotEmpty);
    for (final bar in bars) {
      expect(bar.size.height, 8);
    }
  });

  testWidgets('shows the no-task copy when nothing was updated', (
    tester,
  ) async {
    await pumpHeader(
      tester,
      snapshots: [
        homeSnapshotFixture(
          module: MobileModule.audit,
          tasks: [
            homeTaskFixture(
              module: MobileModule.audit,
              updatedAt: DateTime(2026, 12, 10, 22),
            ),
          ],
        ),
      ],
    );

    expect(
      find.text('Tidak ada pembaruan di hari kerja sebelumnya.'),
      findsOneWidget,
    );
  });

  testWidgets('keeps other modules visible when one module fails', (
    tester,
  ) async {
    await pumpHeader(
      tester,
      modules: const [MobileModule.audit, MobileModule.fiveS],
      snapshots: [
        homeSnapshotFixture(
          module: MobileModule.audit,
          tasks: [
            homeTaskFixture(
              module: MobileModule.audit,
              updatedAt: DateTime(2026, 12, 11, 9, 50),
            ),
          ],
        ),
        homeSnapshotFixture(
          module: MobileModule.fiveS,
          error: const AppFailure(message: 'down'),
        ),
      ],
    );

    expect(find.text('Audit Internal'), findsWidgets);
    expect(find.text('5S'), findsOneWidget);
    expect(find.byTooltip('Coba lagi'), findsOneWidget);
  });

  testWidgets('shows the compact error and retry when the dashboard fails', (
    tester,
  ) async {
    await pumpHeader(
      tester,
      snapshots: const [],
      error: const AppFailure(message: 'Server sibuk.'),
    );

    expect(find.text('Server sibuk.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
