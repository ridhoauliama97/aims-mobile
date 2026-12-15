import 'package:aims_mobile/core/widgets/status_badge.dart';
import 'package:aims_mobile/features/audits/widgets/audit_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

void main() {
  testWidgets('audit card shows the plan number, title, and status', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AuditCard(
            plan: planFixture('2026-0001'),
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('AP-2026-0001'), findsOneWidget);
    expect(find.text('Audit 2026-0001'), findsOneWidget);
    expect(find.byType(StatusBadge), findsOneWidget);
    expect(find.text('Lead'), findsNothing);
    expect(find.text('Anggota'), findsNothing);
  });

  testWidgets('shows the verification notch only when requested', (
    tester,
  ) async {
    Future<void> pump({required bool needsVerification}) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AuditCard(
            plan: planFixture('2026-0001', status: 'submitted'),
            needsVerification: needsVerification,
            onTap: () {},
          ),
        ),
      ),
    );

    await pump(needsVerification: true);
    expect(find.text('Perlu diselesaikan'), findsOneWidget);

    await pump(needsVerification: false);
    expect(find.text('Perlu diselesaikan'), findsNothing);
  });
}
