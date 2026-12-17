import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/app/providers.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/cache/capa_cache.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/data/models/lookup_option.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/models/workflow_action.dart';
import 'package:aims_mobile/data/models/user_profile.dart';
import 'package:aims_mobile/data/repositories/capa_repository.dart';
import 'package:aims_mobile/data/repositories/finding_repository.dart';
import 'package:aims_mobile/data/repositories/lookup_repository.dart';
import 'package:aims_mobile/features/capa/capa_list_controller.dart';
import 'package:aims_mobile/features/capa/capa_list_screen.dart';
import 'package:aims_mobile/features/capa/finding_detail_screen.dart';
import 'package:aims_mobile/features/home/module_access.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _FakeCapaListController extends CapaListController {
  @override
  Future<CapaListState> build() async =>
      const CapaListState(items: [], total: 0, page: 1);

  @override
  Future<void> refresh({bool silent = false}) async {}
}

final _ownerProfile = profileWith(
  roles: const ['FINDING_OWNER'],
  permissions: const [
    'findings:read',
    'corrective_actions:read',
    'corrective_actions:create',
  ],
);

Future<void> pumpTabs(
  WidgetTester tester, {
  required FakeFindingApi findings,
  required UserProfile profile,
}) async {
  final dir = Directory.systemTemp.createTempSync('aims-findings');
  addTearDown(() => dir.delete(recursive: true));
  final capaApi = FakeCapaApi();
  final lookups = FakeLookupApi()
    ..optionsResult['/users'] = const [
      LookupOption(id: 'user-owner', label: 'demo.owner — Pemilik', raw: {}),
    ];
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const CapaListScreen()),
      GoRoute(
        path: '/capa/findings/:findingId',
        builder: (_, state) => FindingDetailScreen(
          findingId: state.pathParameters['findingId']!,
        ),
      ),
      GoRoute(
        path: '/capa/findings/:findingId/capa/new',
        builder: (_, _) => const Text('capa create'),
      ),
      GoRoute(
        path: '/capa/findings/:findingId/edit',
        builder: (_, _) => const Text('finding edit'),
      ),
      GoRoute(path: '/capa/:id', builder: (_, _) => const Text('capa')),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionControllerProvider.overrideWith(
          () => FakeSessionController(
            session: SessionAuthenticated(profile: profile),
          ),
        ),
        accessibleModulesProvider.overrideWithValue(const [
          MobileModule.audit,
          MobileModule.capa,
        ]),
        syncControllerProvider.overrideWith(FakeSyncController.new),
        capaListControllerProvider.overrideWith(_FakeCapaListController.new),
        findingRepositoryProvider.overrideWithValue(
          FindingRepository(findings),
        ),
        findingEvidenceApiProvider.overrideWithValue(FakeFindingEvidenceApi()),
        commentApiProvider.overrideWithValue(EmptyCommentApi()),
        appSupportDirProvider.overrideWithValue(dir),
        lookupRepositoryProvider.overrideWithValue(LookupRepository(lookups)),
        capaRepositoryProvider.overrideWithValue(
          CapaRepository(capaApi, CapaCache(LocalStore(dir))),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an owner sees assigned findings from my work', (tester) async {
    final findings = FakeFindingApi()
      ..myFindingsResult = [findingFixture()]
      ..listResult = PageResult(
        items: [findingFixture(id: 'other', findingNo: 'FND-OTHER')],
        page: 1,
        pageSize: 50,
        total: 1,
      );
    findings.detailResult = findingDetailFixture();

    await pumpTabs(tester, findings: findings, profile: _ownerProfile);

    expect(find.text('Temuan'), findsOneWidget);
    expect(find.text('FND-2026-0001'), findsOneWidget);
    expect(find.text('FND-OTHER'), findsNothing);
    expect(findings.myFindingsCalls, 1);
    expect(findings.listCalls, 0);

    await tester.tap(find.text('FND-2026-0001'));
    await tester.pumpAndSettle();

    expect(find.text('Log shift belum lengkap'), findsOneWidget);
    expect(find.text('Catatan shift belum diisi lengkap.'), findsOneWidget);
    expect(find.text('Buat CAPA'), findsOneWidget);
    expect(findings.detailCalls, 1);

    await tester.tap(find.text('Buat CAPA'));
    await tester.pumpAndSettle();

    expect(find.text('capa create'), findsOneWidget);
  });

  testWidgets('a reject action requires a comment before transition', (
    tester,
  ) async {
    final findings = FakeFindingApi()
      ..myFindingsResult = [findingFixture()]
      ..detailResult = findingDetailFixture(
        status: 'waiting_verification',
        actions: const [
          WorkflowAction(
            actionCode: 'reject',
            name: 'Reject',
            toStateCode: 'rejected',
            requiresComment: true,
            requiresEvidence: false,
          ),
        ],
      );

    await pumpTabs(tester, findings: findings, profile: _ownerProfile);
    await tester.tap(find.text('FND-2026-0001'));
    await tester.pumpAndSettle();

    expect(find.text('Tolak'), findsOneWidget);
    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim'));
    await tester.pumpAndSettle();
    expect(find.text('Komentar wajib diisi.'), findsOneWidget);
    expect(findings.transitionCalls, 0);

    await tester.enterText(
      find.byKey(const Key('finding-comment')),
      'Bukti belum cukup.',
    );
    await tester.tap(find.text('Kirim'));
    await tester.pumpAndSettle();

    expect(findings.transitionCalls, 1);
    expect(findings.lastTransitionAction, 'reject');
    expect(findings.lastComment, 'Bukti belum cukup.');
  });

  testWidgets('an assign action sends the selected user', (tester) async {
    final findings = FakeFindingApi()
      ..myFindingsResult = [findingFixture(status: 'open')]
      ..detailResult = findingDetailFixture(
        status: 'open',
        actions: const [
          WorkflowAction(
            actionCode: 'assign',
            name: 'Assign',
            toStateCode: 'assigned',
            requiresComment: false,
            requiresEvidence: false,
          ),
        ],
      );

    await pumpTabs(tester, findings: findings, profile: _ownerProfile);
    await tester.tap(find.text('FND-2026-0001'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tugaskan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengguna'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('demo.owner — Pemilik'));
    await tester.pumpAndSettle();

    expect(findings.transitionCalls, 1);
    expect(findings.lastTransitionAction, 'assign');
    expect(findings.lastAssigneeUserId, 'user-owner');
  });

  testWidgets('an editable finding exposes the edit action with permission', (
    tester,
  ) async {
    final profile = profileWith(
      roles: const ['FINDING_OWNER'],
      permissions: const [
        'findings:read',
        'findings:update',
        'corrective_actions:read',
        'corrective_actions:create',
      ],
    );
    final findings = FakeFindingApi()
      ..myFindingsResult = [findingFixture(status: 'in_progress')]
      ..detailResult = findingDetailFixture(status: 'in_progress');

    await pumpTabs(tester, findings: findings, profile: profile);
    await tester.tap(find.text('FND-2026-0001'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ubah temuan'));
    await tester.pumpAndSettle();
    expect(find.text('finding edit'), findsOneWidget);
  });

  testWidgets('other readers see the full findings list', (tester) async {
    final findings = FakeFindingApi()
      ..myFindingsResult = [findingFixture()]
      ..listResult = const PageResult(
        items: [
          Finding(
            id: 'f2',
            findingNo: 'FND-2026-0002',
            status: 'in_progress',
            title: 'Temuan dari audit',
          ),
        ],
        page: 1,
        pageSize: 50,
        total: 1,
      );

    await pumpTabs(tester, findings: findings, profile: profileWith());

    expect(find.text('FND-2026-0002'), findsOneWidget);
    expect(find.text('FND-2026-0001'), findsNothing);
    expect(findings.listCalls, 1);
    expect(findings.myFindingsCalls, 0);
  });
}
