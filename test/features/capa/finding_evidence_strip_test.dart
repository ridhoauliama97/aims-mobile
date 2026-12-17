import 'dart:io';

import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/models/attachment.dart';
import 'package:aims_mobile/data/outbox/outbox_queue.dart';
import 'package:aims_mobile/data/outbox/outbox_store.dart';
import 'package:aims_mobile/features/capa/widgets/finding_evidence_strip.dart';
import 'package:aims_mobile/features/sync/sync_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

void main() {
  testWidgets('shows finding evidence empty state and count', (tester) async {
    final queue = OutboxQueue(
      OutboxStore(
        LocalStore(
          Directory('${Directory.systemTemp.path}/aims-finding-strip-widget'),
        ),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          outboxQueueProvider.overrideWithValue(queue),
          syncControllerProvider.overrideWith(FakeSyncController.new),
          findingEvidenceListProvider.overrideWith(
            (ref, findingId) async => const <Attachment>[],
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: FindingEvidenceStrip(findingId: 'f1', enabled: true),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Bukti temuan'), findsOneWidget);
    expect(find.text('Belum ada foto.'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
  });
}
