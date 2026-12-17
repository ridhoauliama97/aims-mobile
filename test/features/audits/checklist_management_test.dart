import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/data/models/checklist_template.dart';
import 'package:aims_mobile/data/models/lookup_option.dart';
import 'package:aims_mobile/features/audits/checklist_access.dart';
import 'package:aims_mobile/features/audits/checklist_template_detail_screen.dart';
import 'package:aims_mobile/features/audits/checklist_templates_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

const _managedPermissions = [
  'audit_checklists:read',
  'audit_checklists:create',
  'audit_checklists:update',
  'audit_checklists:publish',
];

const _publishedVersion = ChecklistTemplateVersion(
  id: 'v1',
  versionNo: 1,
  status: 'published',
  sections: [
    ChecklistSection(
      id: 's1',
      sectionNo: '1',
      title: 'Kepemimpinan',
      sequenceNo: 1,
      items: [
        ChecklistItem(
          id: 'i1',
          itemNo: '1.1',
          questionText: 'Apakah ada bukti?',
          guidance: 'Periksa dokumen',
          expectedEvidence: null,
          sequenceNo: 1,
          isRequired: true,
        ),
      ],
    ),
  ],
);

ChecklistTemplateVersion _draftVersion({String status = 'draft'}) =>
    ChecklistTemplateVersion(
      id: 'v2',
      versionNo: 2,
      status: status,
      sections: _publishedVersion.sections,
    );

ChecklistTemplateDetail _detail({
  required ChecklistTemplateVersion selected,
  List<ChecklistTemplateVersion>? versions,
  String currentVersionId = 'v1',
}) => ChecklistTemplateDetail(
  id: 't1',
  code: 'DEMO-CHK',
  name: 'Checklist Demo',
  description: 'Checklist untuk uji',
  currentVersionId: currentVersionId,
  versions:
      versions ??
      [
        if (selected.id != 'v1') _draftVersion(status: selected.status),
        _publishedVersion,
      ],
  selectedVersion: selected,
);

Widget _app({
  required Widget home,
  required FakeAuditChecklistApi api,
  required List<String> permissions,
  List<LookupOption> isoOptions = const [],
  List<LookupOption> bankOptions = const [],
  List<LookupOption> activityOptions = const [],
}) {
  return ProviderScope(
    overrides: [
      auditChecklistApiProvider.overrideWithValue(api),
      currentUserProfileProvider.overrideWithValue(
        profileWith(roles: const ['AUDIT_MANAGER'], permissions: permissions),
      ),
      checklistTemplatesProvider.overrideWith((ref) async => const []),
      auditQuestionBanksProvider.overrideWith((ref) async => bankOptions),
      isoRequirementsProvider.overrideWith((ref) async => isoOptions),
      masterActivitiesProvider.overrideWith((ref) async => activityOptions),
    ],
    child: MaterialApp(home: home),
  );
}

void main() {
  test('checklist management permission helpers', () {
    final manager = profileWith(permissions: _managedPermissions);
    final member = profileWith(permissions: const ['audit_checklists:read']);

    expect(canCreateChecklists(manager), isTrue);
    expect(canUpdateChecklists(manager), isTrue);
    expect(canPublishChecklists(manager), isTrue);
    expect(canManageChecklists(manager), isTrue);
    expect(canCreateChecklists(member), isFalse);
    expect(canUpdateChecklists(member), isFalse);
    expect(canPublishChecklists(member), isFalse);
    expect(canManageChecklists(member), isFalse);
  });

  testWidgets('lists checklist templates', (tester) async {
    final api = FakeAuditChecklistApi()
      ..templatesResult = const [
        ChecklistTemplate(
          id: 't1',
          code: 'DEMO-CHK',
          name: 'Checklist Demo',
          currentVersionId: 'v1',
        ),
        ChecklistTemplate(
          id: 't2',
          code: 'NEW-CHK',
          name: 'Checklist Baru',
          currentVersionId: null,
        ),
      ];

    await tester.pumpWidget(
      _app(
        home: const ChecklistTemplatesScreen(),
        api: api,
        permissions: _managedPermissions,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Checklist Demo'), findsOneWidget);
    expect(find.text('DEMO-CHK · Published tersedia'), findsOneWidget);
    expect(find.text('Checklist Baru'), findsOneWidget);
    expect(find.text('NEW-CHK · Belum published'), findsOneWidget);
    expect(find.byKey(const Key('checklist-new-template')), findsOneWidget);
  });

  testWidgets('read-only user gets no new-template button', (tester) async {
    final api = FakeAuditChecklistApi()..templatesResult = const [];

    await tester.pumpWidget(
      _app(
        home: const ChecklistTemplatesScreen(),
        api: api,
        permissions: const ['audit_checklists:read'],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('checklist-new-template')), findsNothing);
    expect(find.text('Belum ada template checklist.'), findsOneWidget);
  });

  testWidgets('creates a new template and opens its draft detail', (
    tester,
  ) async {
    final api = FakeAuditChecklistApi()
      ..templatesResult = const []
      ..newTemplateId = 't-new';
    final router = GoRouter(
      initialLocation: '/audits/checklists',
      routes: [
        GoRoute(
          path: '/audits/checklists',
          builder: (context, state) => const ChecklistTemplatesScreen(),
        ),
        GoRoute(
          path: '/audits/checklists/:templateId',
          builder: (context, state) => Scaffold(
            body: Text('DETAIL ${state.pathParameters['templateId']}'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          auditChecklistApiProvider.overrideWithValue(api),
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              roles: const ['AUDIT_MANAGER'],
              permissions: _managedPermissions,
            ),
          ),
          checklistTemplatesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('checklist-new-template')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('checklist-template-submit')));
    await tester.pump();
    expect(find.text('Kode dan nama wajib diisi.'), findsOneWidget);
    expect(
      api.calls.where((call) => call.startsWith('createTemplate')),
      isEmpty,
    );

    await tester.enterText(
      find.byKey(const Key('checklist-template-code')),
      'CHK-NEW',
    );
    await tester.enterText(
      find.byKey(const Key('checklist-template-name')),
      'Checklist Baru',
    );
    await tester.enterText(
      find.byKey(const Key('checklist-template-description')),
      'Deskripsi',
    );
    await tester.tap(find.byKey(const Key('checklist-template-submit')));
    await tester.pumpAndSettle();

    expect(api.calls, contains('createTemplate:CHK-NEW'));
    expect(api.lastTemplateName, 'Checklist Baru');
    expect(api.lastTemplateDescription, 'Deskripsi');
    expect(find.text('DETAIL t-new'), findsOneWidget);
  });

  testWidgets('published template is read-only and offers create draft', (
    tester,
  ) async {
    final api = FakeAuditChecklistApi()
      ..detailResult = _detail(selected: _publishedVersion);

    await tester.pumpWidget(
      _app(
        home: const ChecklistTemplateDetailScreen(templateId: 't1'),
        api: api,
        permissions: _managedPermissions,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Checklist Demo'), findsOneWidget);
    expect(find.text('v1 · Published'), findsOneWidget);
    expect(find.textContaining('published bersifat beku'), findsOneWidget);
    expect(find.byKey(const Key('checklist-create-draft')), findsOneWidget);
    expect(find.byKey(const Key('checklist-add-section')), findsNothing);
    expect(find.byKey(const Key('checklist-publish')), findsNothing);
  });

  testWidgets('creates draft, adds a section, adds a question, and deletes', (
    tester,
  ) async {
    final api = FakeAuditChecklistApi()
      ..draftId = 'v2'
      ..detailResult = _detail(selected: _publishedVersion);

    await tester.pumpWidget(
      _app(
        home: const ChecklistTemplateDetailScreen(templateId: 't1'),
        api: api,
        permissions: _managedPermissions,
      ),
    );
    await tester.pumpAndSettle();

    api.detailResult = _detail(
      selected: _draftVersion(),
      currentVersionId: 'v1',
    );
    await tester.tap(find.byKey(const Key('checklist-create-draft')));
    await tester.pumpAndSettle();

    expect(api.calls, contains('createDraft:t1'));
    expect(find.text('v2 · Draft'), findsOneWidget);
    expect(find.textContaining('Versi draft bisa diubah'), findsOneWidget);
    expect(find.byKey(const Key('checklist-add-section')), findsOneWidget);
    expect(find.byKey(const Key('checklist-publish')), findsOneWidget);

    await tester.tap(find.byKey(const Key('checklist-add-section')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('checklist-form-primary')),
      'Bagian Baru',
    );
    await tester.tap(find.byKey(const Key('checklist-form-submit')));
    await tester.pumpAndSettle();

    expect(api.lastVersionId, 'v2');
    expect(api.lastSectionTitle, 'Bagian Baru');
    expect(api.lastSectionNo, '2');
    expect(api.lastSectionSequence, 2);

    await tester.tap(find.byKey(const Key('checklist-add-item-s1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('checklist-form-primary')),
      'Pertanyaan baru?',
    );
    await tester.enterText(
      find.byKey(const Key('checklist-form-secondary')),
      'Lihat lagi',
    );
    await tester.tap(find.byKey(const Key('checklist-form-submit')));
    await tester.pumpAndSettle();

    expect(api.lastSectionId, 's1');
    expect(api.lastQuestionText, 'Pertanyaan baru?');
    expect(api.lastItemNo, '1.2');
    expect(api.lastGuidance, 'Lihat lagi');
    expect(api.lastItemSequence, 2);

    await tester.tap(find.byKey(const Key('checklist-delete-item-i1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('deleteItem:i1'));

    await tester.tap(find.byKey(const Key('checklist-delete-section-s1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('deleteSection:s1'));
  });

  testWidgets('edits a question and links or unlinks an ISO requirement', (
    tester,
  ) async {
    final api = FakeAuditChecklistApi()
      ..detailResult = _detail(selected: _draftVersion());
    const iso = LookupOption(
      id: 'iso1',
      label: 'ISO 9001 8.5',
      raw: {},
    );
    const activity = LookupOption(
      id: 'act1',
      label: 'MA-001 — Verifikasi dokumen',
      raw: {},
    );

    await tester.pumpWidget(
      _app(
        home: const ChecklistTemplateDetailScreen(templateId: 't1'),
        api: api,
        permissions: _managedPermissions,
        isoOptions: const [iso],
        activityOptions: const [activity],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('checklist-edit-item-i1')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('checklist-form-primary')))
          .controller!
          .text,
      'Apakah ada bukti?',
    );
    await tester.enterText(
      find.byKey(const Key('checklist-form-primary')),
      'Pertanyaan sudah diubah?',
    );
    await tester.enterText(
      find.byKey(const Key('checklist-form-secondary')),
      'Panduan baru',
    );
    await tester.enterText(
      find.byKey(const Key('checklist-form-expected')),
      'Dokumen hasil',
    );
    await tester.tap(find.byKey(const Key('checklist-form-activity')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MA-001 — Verifikasi dokumen').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('checklist-form-required')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('checklist-form-submit')));
    await tester.pumpAndSettle();

    expect(api.calls, contains('updateItem:i1'));
    expect(api.lastQuestionText, 'Pertanyaan sudah diubah?');
    expect(api.lastGuidance, 'Panduan baru');
    expect(api.lastExpectedEvidence, 'Dokumen hasil');
    expect(api.lastMasterActivityId, 'act1');
    expect(api.lastIsRequired, isFalse);

    await tester.tap(find.byKey(const Key('checklist-add-iso-i1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('checklist-iso-option-iso1')));
    await tester.pumpAndSettle();
    expect(api.calls, contains('addIsoLink:i1:iso1'));

    api.detailResult = _detail(
      selected: ChecklistTemplateVersion(
        id: 'v2',
        versionNo: 2,
        status: 'draft',
        sections: const [
          ChecklistSection(
            id: 's1',
            sectionNo: '1',
            title: 'Kepemimpinan',
            sequenceNo: 1,
            items: [
              ChecklistItem(
                id: 'i1',
                itemNo: '1.1',
                questionText: 'Apakah ada bukti?',
                guidance: null,
                expectedEvidence: null,
                sequenceNo: 1,
                isRequired: true,
                isoLinks: [
                  ChecklistIsoLink(
                    id: 'link1',
                    isoRequirementId: 'iso1',
                    isoRequirementVersionId: null,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
    // Reload by switching to the published version and back to draft.
    await tester.tap(find.byKey(const Key('checklist-version-v1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('checklist-version-v2')));
    await tester.pumpAndSettle();
    expect(find.text('ISO 9001 8.5'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('checklist-iso-link-link1')),
        matching: find.byIcon(Icons.close),
      ),
    );
    await tester.pumpAndSettle();
    expect(api.calls, contains('removeIsoLink:link1'));
  });

  testWidgets('adds a question with a question bank selection', (
    tester,
  ) async {
    final api = FakeAuditChecklistApi()
      ..detailResult = _detail(selected: _draftVersion());
    const bank = LookupOption(
      id: 'bank1',
      label: 'DEMO-QB — Bank pertanyaan ISO 9001',
      raw: {},
    );

    await tester.pumpWidget(
      _app(
        home: const ChecklistTemplateDetailScreen(templateId: 't1'),
        api: api,
        permissions: _managedPermissions,
        bankOptions: const [bank],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('checklist-add-item-s1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('checklist-form-bank')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DEMO-QB — Bank pertanyaan ISO 9001').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('checklist-form-primary')),
      'Pertanyaan dari bank?',
    );
    await tester.tap(find.byKey(const Key('checklist-form-submit')));
    await tester.pumpAndSettle();

    expect(api.lastQuestionText, 'Pertanyaan dari bank?');
    expect(api.lastQuestionBankId, 'bank1');
  });

  testWidgets('publishes a draft and refreshes to read-only published state', (
    tester,
  ) async {
    final api = FakeAuditChecklistApi()
      ..detailResult = _detail(selected: _draftVersion());

    await tester.pumpWidget(
      _app(
        home: const ChecklistTemplateDetailScreen(templateId: 't1'),
        api: api,
        permissions: _managedPermissions,
      ),
    );
    await tester.pumpAndSettle();

    api.detailResult = _detail(
      selected: _draftVersion(status: 'published'),
      versions: [
        _draftVersion(status: 'published'),
        const ChecklistTemplateVersion(
          id: 'v1',
          versionNo: 1,
          status: 'retired',
        ),
      ],
      currentVersionId: 'v2',
    );
    await tester.tap(find.byKey(const Key('checklist-publish')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Publikasikan'),
      ),
    );
    await tester.pumpAndSettle();

    expect(api.calls, contains('publish:v2'));
    expect(find.text('v2 · Published'), findsOneWidget);
    expect(find.textContaining('published bersifat beku'), findsOneWidget);
    expect(find.byKey(const Key('checklist-add-section')), findsNothing);
    expect(find.byKey(const Key('checklist-publish')), findsNothing);
  });

  testWidgets('shows backend publish error and keeps draft editable', (
    tester,
  ) async {
    final api = FakeAuditChecklistApi()
      ..detailResult = _detail(selected: _draftVersion())
      ..publishError = const AppFailure(
        message: 'Section "Kepemimpinan" has no items',
        statusCode: 422,
      );

    await tester.pumpWidget(
      _app(
        home: const ChecklistTemplateDetailScreen(templateId: 't1'),
        api: api,
        permissions: _managedPermissions,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('checklist-publish')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Publikasikan'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Section "Kepemimpinan" has no items'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('checklist-add-section')), findsOneWidget);
    expect(find.byKey(const Key('checklist-publish')), findsOneWidget);
  });

  testWidgets('read-only permission hides all mutation controls on a draft', (
    tester,
  ) async {
    final api = FakeAuditChecklistApi()
      ..detailResult = _detail(selected: _draftVersion());

    await tester.pumpWidget(
      _app(
        home: const ChecklistTemplateDetailScreen(templateId: 't1'),
        api: api,
        permissions: const ['audit_checklists:read'],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('tidak memiliki izin mengubah'), findsOneWidget);
    expect(find.byKey(const Key('checklist-add-section')), findsNothing);
    expect(find.byKey(const Key('checklist-add-item-s1')), findsNothing);
    expect(find.byKey(const Key('checklist-delete-section-s1')), findsNothing);
    expect(find.byKey(const Key('checklist-delete-item-i1')), findsNothing);
    expect(find.byKey(const Key('checklist-publish')), findsNothing);
    expect(find.byKey(const Key('checklist-create-draft')), findsNothing);
  });
}
