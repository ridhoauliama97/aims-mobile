import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/api/notification_api.dart';
import 'package:aims_mobile/data/api/search_api.dart';
import 'package:aims_mobile/data/api/workspace_api.dart';
import 'package:aims_mobile/data/models/audit_log.dart';
import 'package:aims_mobile/data/models/home_work.dart';
import 'package:aims_mobile/data/models/notification.dart';
import 'package:aims_mobile/data/models/search.dart';
import 'package:aims_mobile/data/models/workspace.dart';
import 'package:aims_mobile/features/home/home_providers.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:aims_mobile/features/workspace/approval_center_screen.dart';
import 'package:aims_mobile/features/workspace/audit_trail_screen.dart';
import 'package:aims_mobile/features/workspace/global_search_screen.dart';
import 'package:aims_mobile/features/workspace/notifications_screen.dart';
import 'package:aims_mobile/features/workspace/saved_views_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

class _FakeNotificationApi implements NotificationApi {
  _FakeNotificationApi(this.data);

  NotificationSummaryData data;
  final List<String> readCalls = [];
  int readAllCalls = 0;

  @override
  Future<NotificationSummaryData> summary() async => data;

  @override
  Future<void> markRead(String recipientId) async {
    readCalls.add(recipientId);
  }

  @override
  Future<void> markAllRead() async {
    readAllCalls += 1;
  }
}

class _FakeSearchApi implements SearchApi {
  _FakeSearchApi(this.groups);

  final List<AppSearchGroup> groups;
  String? lastQuery;

  @override
  Future<List<AppSearchGroup>> search(String query) async {
    lastQuery = query;
    return groups;
  }
}

class _FakeWorkspaceApi implements WorkspaceApi {
  _FakeWorkspaceApi({
    required this.favoritesResult,
    required this.savedViewsResult,
  });

  List<WorkspaceFavorite> favoritesResult;
  List<SavedView> savedViewsResult;
  final List<String> deletedFavorites = [];
  final List<String> deletedViews = [];
  final List<({String scope, String name, String search})> savedCalls = [];

  @override
  Future<List<SavedView>> savedViews(String scope) async =>
      savedViewsResult.where((view) => view.scope == scope).toList();

  @override
  Future<void> saveView({
    required String scope,
    required String name,
    required String search,
  }) async {
    savedCalls.add((scope: scope, name: name, search: search));
    savedViewsResult = [
      ...savedViewsResult,
      SavedView(
        id: 'v${savedViewsResult.length + 1}',
        scope: scope,
        name: name,
        search: search,
        filters: const {},
        isShared: false,
      ),
    ];
  }

  @override
  Future<void> deleteSavedView(String id) async {
    deletedViews.add(id);
    savedViewsResult = savedViewsResult.where((v) => v.id != id).toList();
  }

  @override
  Future<List<WorkspaceFavorite>> favorites() async => favoritesResult;

  @override
  Future<void> removeFavorite(String href) async {
    deletedFavorites.add(href);
    favoritesResult =
        favoritesResult.where((f) => f.href != href).toList();
  }
}

void main() {
  testWidgets('notifications show unread items and mark read', (tester) async {
    final api = _FakeNotificationApi(
      const NotificationSummaryData(
        unreadCount: 1,
        items: [
          AppNotification(
            id: 'r1',
            notificationId: 'n1',
            notificationType: 'approval_pending',
            title: '1 CAPA menunggu verifikasi',
            body: 'Buka tugas',
            sourceType: 'corrective_action',
            sourceId: null,
            createdAt: null,
            readAt: null,
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [notificationApiProvider.overrideWithValue(api)],
        child: const MaterialApp(home: NotificationsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 CAPA menunggu verifikasi'), findsOneWidget);
    expect(find.text('1 belum dibaca'), findsOneWidget);
    expect(
      find.byKey(const Key('notifications-header-badge')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('notifications-header-badge')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('notification-r1')));
    await tester.pumpAndSettle();
    expect(api.readCalls, ['r1']);
    await tester.tap(find.byKey(const Key('notifications-read-all')));
    await tester.pumpAndSettle();
    expect(api.readAllCalls, 1);
  });

  testWidgets('global search shows grouped hits', (tester) async {
    final api = _FakeSearchApi(const [
      AppSearchGroup(
        key: 'findings',
        label: 'Temuan',
        hits: [
          AppSearchHit(
            id: 'f1',
            code: 'FND-1',
            title: 'Area kotor',
            href: '/findings/f1',
          ),
        ],
      ),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [searchApiProvider.overrideWithValue(api)],
        child: const MaterialApp(home: GlobalSearchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('global-search-field')),
      'kotor',
    );
    await tester.tap(find.byKey(const Key('global-search-submit')));
    await tester.pumpAndSettle();

    expect(api.lastQuery, 'kotor');
    expect(find.text('Temuan'), findsOneWidget);
    expect(find.text('Area kotor'), findsOneWidget);
  });

  testWidgets('approval center lists approval items', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeWorkProvider.overrideWith(
            (ref) async => const HomeWork(
              approvals: HomeApprovals(
                total: 1,
                items: [
                  HomeApprovalItem(
                    type: 'corrective_action',
                    id: 'c1',
                    code: 'CAPA-1',
                    title: 'Perbaiki dokumen',
                    href: '/corrective-actions/c1',
                    requesterName: 'Budi',
                  ),
                ],
              ),
            ),
          ),
        ],
        child: const MaterialApp(home: ApprovalCenterScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pusat Persetujuan'), findsOneWidget);
    expect(find.textContaining('CAPA-1'), findsOneWidget);
    expect(find.text('Pemohon: Budi'), findsOneWidget);
  });

  testWidgets('saved views screen lists favorites and saved views', (
    tester,
  ) async {
    final api = _FakeWorkspaceApi(
      favoritesResult: const [
        WorkspaceFavorite(
          id: 'fav1',
          href: '/findings/f1',
          title: 'Temuan favorit',
        ),
      ],
      savedViewsResult: const [
        SavedView(
          id: 'v1',
          scope: 'findings',
          name: 'Temuan terbuka',
          search: 'kotor',
          filters: {},
          isShared: false,
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [workspaceApiProvider.overrideWithValue(api)],
        child: const MaterialApp(home: SavedViewsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Temuan favorit'), findsOneWidget);

    await tester.tap(find.text('Tampilan tersimpan'));
    await tester.pumpAndSettle();
    expect(find.text('Temuan terbuka'), findsOneWidget);
    expect(find.textContaining('Cari: kotor'), findsOneWidget);
  });

  testWidgets('saves a new view from the dialog without build errors', (
    tester,
  ) async {
    final api = _FakeWorkspaceApi(
      favoritesResult: const [],
      savedViewsResult: const [],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [workspaceApiProvider.overrideWithValue(api)],
        child: const MaterialApp(home: SavedViewsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tampilan tersimpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saved-view-add')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('saved-view-name')),
      'Temuan kotor',
    );
    await tester.enterText(
      find.byKey(const Key('saved-view-search')),
      'kotor',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Simpan'),
      ),
    );
    await tester.pumpAndSettle();

    expect(api.savedCalls, [
      (scope: 'findings', name: 'Temuan kotor', search: 'kotor'),
    ]);
    expect(find.text('Temuan kotor'), findsOneWidget);
    expect(find.textContaining('Cari: kotor'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('audit trail requires permission', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const []),
          ),
        ],
        child: const MaterialApp(home: AuditTrailScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Akun Anda belum memiliki akses audit trail.'),
      findsOneWidget,
    );
  });

  testWidgets('audit trail lists entries', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const ['audit_logs:read']),
          ),
          auditLogListProvider.overrideWith(
            (ref) async => [
              AuditLogEntry(
                id: 'a1',
                action: 'finding.verified',
                entityType: 'findings',
                entityId: 'f1',
                actorUserId: 'u1',
                outcome: 'success',
                occurredAt: DateTime(2026, 12, 17),
              ),
            ],
          ),
        ],
        child: const MaterialApp(home: AuditTrailScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('finding.verified'), findsOneWidget);
    expect(find.textContaining('findings · f1'), findsOneWidget);
  });
}
