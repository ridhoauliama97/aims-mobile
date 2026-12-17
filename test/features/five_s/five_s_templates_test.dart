import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/api/five_s_template_api.dart';
import 'package:aims_mobile/data/models/five_s_template.dart';
import 'package:aims_mobile/features/five_s/five_s_templates_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

const _domains = [
  FiveSDomainRef(id: 'd1', code: 'SORT', name: 'Sort'),
  FiveSDomainRef(id: 'd2', code: 'SHINE', name: 'Shine'),
];

FiveSCriterion _criterion(String id, {String? no, String? description}) =>
    FiveSCriterion(
      id: id,
      domainId: 'd1',
      criterionNo: no ?? '1.1',
      description: description ?? 'Kriteria $id',
      maxScore: 5,
      weight: 1,
      sequenceNo: 1,
      isRequired: true,
      acceptanceCriteria: 'Sesuai standar',
      evidenceRequired: false,
      evidenceGuidance: null,
    );

FiveSTemplateDetail _detail({
  required FiveSTemplateVersion selected,
  required List<FiveSTemplateVersion> versions,
}) => FiveSTemplateDetail(
  id: 't1',
  code: '5S-01',
  name: 'Template 5S',
  description: 'Demo',
  currentVersionId: 'v1',
  versions: versions,
  domains: _domains,
  selectedVersion: selected,
);

class _FakeFiveSTemplateApi implements FiveSTemplateApi {
  _FakeFiveSTemplateApi(this.detailResult, this.templatesResult);

  FiveSTemplateDetail detailResult;
  List<FiveSTemplate> templatesResult;
  final List<String> calls = [];
  String? lastDescription;
  double? lastWeight;
  Map<String, dynamic>? lastConfig;

  @override
  Future<List<FiveSTemplate>> templates() async => templatesResult;

  @override
  Future<FiveSTemplateDetail> detail(
    String templateId, {
    String? versionId,
  }) async => detailResult;

  @override
  Future<String> createDraftVersion(String templateId) async {
    calls.add('createDraft:$templateId');
    return 'v2';
  }

  @override
  Future<void> publishVersion(String versionId) async {
    calls.add('publish:$versionId');
  }

  @override
  Future<void> createCriterion({
    required String versionId,
    required String domainId,
    required String description,
    String? criterionNo,
    double? maxScore,
    double? weight,
    int? sequenceNo,
    required bool isRequired,
    required bool evidenceRequired,
    String? acceptanceCriteria,
    String? evidenceGuidance,
  }) async {
    calls.add('createCriterion:$versionId');
    lastDescription = description;
    lastWeight = weight;
  }

  @override
  Future<void> updateCriterion(
    String criterionId, {
    String? domainId,
    String? criterionNo,
    String? description,
    double? maxScore,
    double? weight,
    int? sequenceNo,
    bool? isRequired,
    bool? evidenceRequired,
    String? acceptanceCriteria,
    String? evidenceGuidance,
  }) async {
    calls.add('updateCriterion:$criterionId');
    lastDescription = description;
    lastWeight = weight;
  }

  @override
  Future<void> deleteCriterion(String criterionId) async {
    calls.add('deleteCriterion:$criterionId');
  }

  @override
  Future<void> updateScoringConfig(
    String versionId,
    Map<String, dynamic>? config,
  ) async {
    calls.add('scoring:$versionId');
    lastConfig = config;
  }
}

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  test('parses decimal string max_score and weight from backend', () {
    final criterion = FiveSCriterion.fromJson({
      'id': 'c1',
      'five_s_domain_id': 'd1',
      'criterion_no': '1',
      'description': 'Kriteria',
      'max_score': '4',
      'weight': '2.5',
      'sequence_no': 1,
      'is_required': true,
      'evidence_required': false,
    });
    expect(criterion.maxScore, 4.0);
    expect(criterion.weight, 2.5);
  });

  testWidgets('shows published template detail and create draft button', (
    tester,
  ) async {
    _tall(tester);
    final published = FiveSTemplateVersion(
      id: 'v1',
      versionNo: 1,
      status: 'published',
      scoringConfig: const {
        'domain': {'method': 'average', 'weighted': false},
        'total': {'method': 'average'},
      },
      criteria: [_criterion('c1')],
    );
    final api = _FakeFiveSTemplateApi(
      _detail(selected: published, versions: [published]),
      const [
        FiveSTemplate(
          id: 't1',
          code: '5S-01',
          name: 'Template 5S',
          description: 'Demo',
          currentVersionId: 'v1',
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              permissions: const [
                'five_s_templates:read',
                'five_s_templates:update',
                'five_s_templates:publish',
              ],
            ),
          ),
          fiveSTemplateApiProvider.overrideWithValue(api),
        ],
        child: const MaterialApp(
          home: FiveSTemplateDetailScreen(templateId: 't1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Template 5S'), findsOneWidget);
    expect(find.text('v1 · published'), findsOneWidget);
    expect(find.textContaining('bersifat beku'), findsOneWidget);
    expect(find.byKey(const Key('five-s-create-draft')), findsOneWidget);
    expect(find.textContaining('Kriteria c1'), findsOneWidget);
    expect(find.textContaining('Domain: average'), findsOneWidget);
    expect(find.byKey(const Key('five-s-publish')), findsNothing);
  });

  testWidgets('draft can add criterion, edit scoring, and publish', (
    tester,
  ) async {
    _tall(tester);
    final draft = FiveSTemplateVersion(
      id: 'v2',
      versionNo: 2,
      status: 'draft',
      scoringConfig: const {
        'domain': {'method': 'average', 'weighted': false},
        'total': {'method': 'average'},
      },
      criteria: [_criterion('c1')],
    );
    final api = _FakeFiveSTemplateApi(
      _detail(
        selected: draft,
        versions: [
          draft,
          const FiveSTemplateVersion(
            id: 'v1',
            versionNo: 1,
            status: 'published',
            scoringConfig: null,
          ),
        ],
      ),
      const [],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              permissions: const [
                'five_s_templates:read',
                'five_s_templates:update',
                'five_s_templates:publish',
              ],
            ),
          ),
          fiveSTemplateApiProvider.overrideWithValue(api),
        ],
        child: const MaterialApp(
          home: FiveSTemplateDetailScreen(templateId: 't1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('five-s-publish')), findsOneWidget);

    await tester.tap(find.byKey(const Key('five-s-add-criterion')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('five-s-criterion-description')),
      'Kriteria baru',
    );
    await tester.enterText(
      find.byKey(const Key('five-s-criterion-weight')),
      '2',
    );
    await tester.tap(find.byKey(const Key('five-s-criterion-submit')));
    await tester.pumpAndSettle();
    expect(api.calls, contains('createCriterion:v2'));
    expect(api.lastDescription, 'Kriteria baru');
    expect(api.lastWeight, 2);

    await tester.tap(find.byKey(const Key('five-s-edit-scoring')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('five-s-scoring-weighted')));
    await tester.tap(find.byKey(const Key('five-s-scoring-submit')));
    await tester.pumpAndSettle();
    expect(api.calls, contains('scoring:v2'));
    expect(api.lastConfig?['domain']['weighted'], isTrue);
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .clearSnackBars();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('five-s-publish')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Publikasikan'),
      ),
    );
    await tester.pumpAndSettle();
    expect(api.calls, contains('publish:v2'));
  });

  testWidgets('read-only user sees no edit controls', (tester) async {
    _tall(tester);
    final published = FiveSTemplateVersion(
      id: 'v1',
      versionNo: 1,
      status: 'published',
      scoringConfig: null,
      criteria: [_criterion('c1')],
    );
    final api = _FakeFiveSTemplateApi(
      _detail(selected: published, versions: [published]),
      const [],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const ['five_s_templates:read']),
          ),
          fiveSTemplateApiProvider.overrideWithValue(api),
        ],
        child: const MaterialApp(
          home: FiveSTemplateDetailScreen(templateId: 't1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('five-s-create-draft')), findsNothing);
    expect(find.byKey(const Key('five-s-add-criterion')), findsNothing);
    expect(find.byKey(const Key('five-s-publish')), findsNothing);
  });
}
