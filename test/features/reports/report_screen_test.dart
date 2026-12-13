import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/features/home/module_access.dart';
import 'package:aims_mobile/features/reports/report_providers.dart';
import 'package:aims_mobile/features/reports/report_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

final catalog = [
  reportCatalogItemFixture(
    type: 'audit-closure',
    title: 'Audit Closure',
    category: 'Internal Audit',
  ),
  reportCatalogItemFixture(
    type: 'five-s-assessment',
    title: '5S Assessment',
    category: '5S Management',
  ),
  reportCatalogItemFixture(
    type: 'assessment',
    title: 'P3 Assessment',
    category: 'P3 Leadership',
  ),
  reportCatalogItemFixture(
    type: 'capa-monitoring',
    title: 'CAPA Monitoring',
    category: 'Findings, NCR & CAPA',
  ),
];

Future<void> pumpScreen(
  WidgetTester tester, {
  List<MobileModule> modules = MobileModule.values,
  bool canRead = true,
  Object? catalogError,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        accessibleModulesProvider.overrideWithValue(modules),
        canReadReportsProvider.overrideWithValue(canRead),
        reportCatalogProvider.overrideWith((ref) async {
          if (catalogError != null) {
            throw catalogError;
          }
          return catalog;
        }),
      ],
      child: const MaterialApp(home: ReportScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('admin sees the four mobile categories', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Internal Audit'), findsOneWidget);
    expect(find.text('5S Management'), findsOneWidget);
    expect(find.text('P3 Leadership'), findsOneWidget);
    expect(find.text('Findings, NCR & CAPA'), findsOneWidget);
  });

  testWidgets('an audit-only user sees only Internal Audit', (tester) async {
    await pumpScreen(tester, modules: const [MobileModule.audit]);

    expect(find.text('Audit Closure'), findsOneWidget);
    expect(find.text('5S Assessment'), findsNothing);
    expect(find.text('5S Management'), findsNothing);
  });

  testWidgets('no reports:read shows the no-access state', (tester) async {
    await pumpScreen(tester, canRead: false);

    expect(
      find.text('Akun Anda belum memiliki akses laporan.'),
      findsOneWidget,
    );
  });

  testWidgets('a catalog failure shows the message and retry', (tester) async {
    await pumpScreen(
      tester,
      catalogError: const AppFailure(
        message: 'Server laporan tidak dapat dihubungi.',
      ),
    );

    expect(find.text('Server laporan tidak dapat dihubungi.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('report rows live in one surface per category', (tester) async {
    await pumpScreen(tester, modules: const [MobileModule.audit]);

    expect(find.byType(Card), findsNothing);
    expect(find.text('Audit Closure'), findsOneWidget);
  });
}
