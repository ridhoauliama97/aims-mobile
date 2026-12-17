import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/api/bulk_action_api.dart';
import 'package:aims_mobile/data/models/bulk_action.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/features/capa/bulk_action_screen.dart';
import 'package:aims_mobile/features/capa/finding_list_view.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixtures.dart';

class _FakeBulkActionApi implements BulkActionApi {
  final List<({List<String> ids, String reason})> findingCalls = [];
  final List<({List<String> ids, String reason})> capaCalls = [];
  String? failMessage;

  @override
  Future<BulkCancelResult> cancelFindings({
    required List<String> ids,
    required String reason,
  }) async {
    findingCalls.add((ids: ids, reason: reason));
    return BulkCancelResult(
      total: ids.length,
      succeeded: ids.length,
      failed: 0,
      results: [
        for (final id in ids)
          BulkItemResult(id: id, ok: true, status: 'cancelled'),
      ],
    );
  }

  @override
  Future<BulkCancelResult> cancelCapas({
    required List<String> ids,
    required String reason,
  }) async {
    capaCalls.add((ids: ids, reason: reason));
    return BulkCancelResult(
      total: ids.length,
      succeeded: ids.length,
      failed: 0,
      results: [
        for (final id in ids)
          BulkItemResult(id: id, ok: true, status: 'cancelled'),
      ],
    );
  }
}

Finding _finding(String id, String status) => Finding(
  id: id,
  findingNo: 'FND-$id',
  status: status,
  title: 'Temuan $id',
);

void main() {
  testWidgets('denies access without cancel permission', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const []),
          ),
        ],
        child: const MaterialApp(home: BulkActionScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Akun Anda belum memiliki akses aksi massal.'),
      findsOneWidget,
    );
  });

  testWidgets('selects cancellable finding, validates reason, submits bulk', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _FakeBulkActionApi();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWithValue(
            profileWith(permissions: const ['findings:cancel']),
          ),
          findingListProvider.overrideWith(
            (ref) async => [_finding('f1', 'open'), _finding('f2', 'closed')],
          ),
          bulkActionApiProvider.overrideWithValue(api),
        ],
        child: const MaterialApp(home: BulkActionScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('FND-f1'), findsOneWidget);
    expect(find.text('FND-f2'), findsNothing);

    await tester.tap(find.byKey(const Key('bulk-finding-f1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bulk-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Alasan pembatalan wajib diisi.'), findsOneWidget);
    expect(api.findingCalls, isEmpty);

    await tester.enterText(find.byKey(const Key('bulk-reason')), 'Duplikat');
    await tester.tap(find.byKey(const Key('bulk-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Batalkan 1 item?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('bulk-confirm')));
    await tester.pumpAndSettle();

    expect(api.findingCalls.single.ids, ['f1']);
    expect(api.findingCalls.single.reason, 'Duplikat');
    expect(find.byKey(const Key('bulk-result-dialog')), findsOneWidget);
    expect(find.text('Berhasil: 1'), findsOneWidget);
    expect(find.text('Gagal: 0'), findsOneWidget);
  });
}
