import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/api/audit_program_api.dart';
import 'package:aims_mobile/data/models/audit_program.dart';
import 'package:aims_mobile/features/audits/audit_programs_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

class _FakeAuditProgramApi implements AuditProgramApi {
  _FakeAuditProgramApi(this.items);

  List<AuditProgram> items;
  final List<(String, String)> statusCalls = [];

  @override
  Future<List<AuditProgram>> list({int page = 1, int pageSize = 50}) async {
    return page == 1 ? items : const [];
  }

  @override
  Future<void> updateStatus(String id, String status) async {
    statusCalls.add((id, status));
    items = [
      for (final item in items)
        if (item.id == id)
          AuditProgram(
            id: item.id,
            code: item.code,
            name: item.name,
            description: item.description,
            periodStart: item.periodStart,
            periodEnd: item.periodEnd,
            status: status,
            organizationUnitId: item.organizationUnitId,
            ownerEmployeeId: item.ownerEmployeeId,
            programmeObjectives: item.programmeObjectives,
            auditMethods: item.auditMethods,
            reportingDestination: item.reportingDestination,
          )
        else
          item,
    ];
  }
}

AuditProgram _program(String id, {required String status}) => AuditProgram(
  id: id,
  code: 'PRG-$id',
  name: 'Program Audit $id',
  description: null,
  periodStart: DateTime(2026, 1, 1),
  periodEnd: DateTime(2026, 12, 31),
  status: status,
  organizationUnitId: null,
  ownerEmployeeId: null,
  programmeObjectives: 'Tujuan program',
  auditMethods: 'Wawancara',
  reportingDestination: 'Manajemen',
);

void main() {
  test('parses audit program JSON', () {
    final program = AuditProgram.fromJson({
      'id': 'p1',
      'code': 'PRG',
      'name': 'Program',
      'period_start': '2026-01-01T00:00:00.000Z',
      'period_end': '2026-12-31T00:00:00.000Z',
      'status': 'active',
      'programme_objectives': 'Tujuan',
      'audit_methods': 'Metode',
      'reporting_destination': 'Tujuan laporan',
    });
    expect(program.code, 'PRG');
    expect(program.status, 'active');
    expect(program.canClose, isTrue);
    expect(program.canActivate, isFalse);
  });

  testWidgets('activates a draft program and shows closed status refresh', (
    tester,
  ) async {
    final api = _FakeAuditProgramApi([_program('1', status: 'draft')]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              roles: const ['AUDIT_MANAGER'],
              permissions: const [
                'audit_programs:read',
                'audit_programs:update',
              ],
            ),
          ),
          auditProgramApiProvider.overrideWithValue(api),
          organizationUnitsProvider.overrideWith((ref) async => const {}),
        ],
        child: const MaterialApp(home: AuditProgramsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Program Audit 1'), findsOneWidget);
    expect(find.byKey(const Key('audit-program-activate-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('audit-program-activate-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aktifkan'));
    await tester.pumpAndSettle();

    expect(api.statusCalls, [('1', 'active')]);
    expect(find.byKey(const Key('audit-program-close-1')), findsOneWidget);
  });

  testWidgets('hides status actions for read-only users', (tester) async {
    final api = _FakeAuditProgramApi([_program('1', status: 'draft')]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              roles: const ['AUDITOR'],
              permissions: const ['audit_programs:read'],
            ),
          ),
          auditProgramApiProvider.overrideWithValue(api),
          organizationUnitsProvider.overrideWith((ref) async => const {}),
        ],
        child: const MaterialApp(home: AuditProgramsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Program Audit 1'), findsOneWidget);
    expect(find.byKey(const Key('audit-program-activate-1')), findsNothing);
  });
}
