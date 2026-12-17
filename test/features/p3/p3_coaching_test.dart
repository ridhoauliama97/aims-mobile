import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/api/p3_record_api.dart';
import 'package:aims_mobile/data/models/page_result.dart';
import 'package:aims_mobile/data/models/p3_records.dart';
import 'package:aims_mobile/features/p3/p3_coaching_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

class _FakeP3RecordApi implements P3RecordApi {
  _FakeP3RecordApi(this.items);

  List<CoachingRecord> items;
  final List<Map<String, dynamic>> createCalls = [];
  final List<Map<String, dynamic>> updateCalls = [];
  String? completedFollowupId;

  @override
  Future<PageResult<CoachingRecord>> coaching({
    int page = 1,
    int pageSize = 50,
  }) async => PageResult(
    items: page == 1 ? items : const [],
    page: page,
    pageSize: pageSize,
    total: items.length,
  );

  @override
  Future<CoachingRecord> coachingDetail(String id) async =>
      items.firstWhere((item) => item.id == id);

  @override
  Future<void> createCoaching(Map<String, dynamic> payload) async {
    createCalls.add(payload);
    items = [
      ...items,
      CoachingRecord(
        id: 'new',
        coachingNo: 'COA-NEW',
        coachEmployeeId: payload['coach_employee_id'] as String,
        coachingType: payload['coaching_type'] as String?,
        p3AssessmentId: null,
        coachedAt: null,
        topic: payload['topic'] as String?,
        notes: payload['notes'] as String?,
        organizationUnitId: payload['organization_unit_id'] as String?,
        status: 'recorded',
      ),
    ];
  }

  @override
  Future<void> updateCoaching(String id, Map<String, dynamic> payload) async {
    updateCalls.add({'id': id, ...payload});
  }

  @override
  Future<void> completeFollowup(String followupId) async {
    completedFollowupId = followupId;
  }

  @override
  Future<void> createRecurrence(Map<String, dynamic> payload) async {}

  @override
  Future<void> updateRecurrence(String id, Map<String, dynamic> payload) async {}

  @override
  Future<void> deleteRecurrence(String id) async {}

  @override
  Future<({int generated, int skipped})> generateSchedule(
    String scheduleId,
    String untilIsoDate,
  ) async => (generated: 1, skipped: 0);
}

void main() {
  testWidgets('lists coaching and creates a new record', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _FakeP3RecordApi([
      const CoachingRecord(
        id: 'c1',
        coachingNo: 'COA-1',
        coachEmployeeId: 'e1',
        coachingType: 'Standar kerja',
        p3AssessmentId: null,
        coachedAt: null,
        topic: 'Coaching shift',
        notes: 'Catatan',
        organizationUnitId: 'u1',
        status: 'recorded',
      ),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(
              permissions: const [
                'coaching_records:read',
                'coaching_records:create',
                'coaching_records:update',
              ],
            ),
          ),
          p3RecordApiProvider.overrideWithValue(api),
          p3EmployeesProvider.overrideWith(
            (ref) async => const {'e1': 'Budi Coach'},
          ),
          organizationUnitsProvider.overrideWith(
            (ref) async => const {'u1': 'Produksi Inject'},
          ),
        ],
        child: const MaterialApp(home: P3CoachingScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Coaching shift'), findsOneWidget);
    expect(find.textContaining('Budi Coach'), findsOneWidget);
    expect(find.byKey(const Key('p3-coaching-new')), findsOneWidget);

    await tester.tap(find.byKey(const Key('p3-coaching-new')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('coaching-form-coach')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budi Coach').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('coaching-form-unit')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Produksi Inject').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('coaching-form-topic')),
      'Coaching baru',
    );
    await tester.tap(find.byKey(const Key('coaching-form-submit')));
    await tester.pumpAndSettle();

    expect(api.createCalls.single['coach_employee_id'], 'e1');
    expect(api.createCalls.single['organization_unit_id'], 'u1');
    expect(api.createCalls.single['topic'], 'Coaching baru');
  });
}
