import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/api/comment_api.dart';
import 'package:aims_mobile/data/models/comment.dart';
import 'package:aims_mobile/features/collaboration/comments_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeCommentApi implements CommentApi {
  _FakeCommentApi(this.comments);

  List<EntityComment> comments;
  final List<({String entityType, String entityId, String body})> created = [];

  @override
  Future<List<EntityComment>> list({
    required String entityType,
    required String entityId,
  }) async => comments;

  @override
  Future<EntityComment> create({
    required String entityType,
    required String entityId,
    required String body,
  }) async {
    created.add((entityType: entityType, entityId: entityId, body: body));
    final comment = EntityComment(
      id: 'c${comments.length + 1}',
      entityType: entityType,
      entityId: entityId,
      body: body,
      authorUserId: 'u1',
      authorName: 'Manager',
      authorUsername: 'manager',
      createdAt: DateTime.utc(2026, 12, 17, 8),
    );
    comments = [...comments, comment];
    return comment;
  }
}

EntityComment _comment({
  required String id,
  required String body,
  String authorName = 'Manager',
}) => EntityComment(
  id: id,
  entityType: 'finding',
  entityId: 'f1',
  body: body,
  authorUserId: 'u1',
  authorName: authorName,
  authorUsername: 'manager',
  createdAt: DateTime.utc(2026, 12, 17, 7),
);

void main() {
  testWidgets('renders comments and validates send button', (tester) async {
    final api = _FakeCommentApi([
      _comment(id: 'c1', body: 'Halo @demo.capa.owner cek ini'),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [commentApiProvider.overrideWithValue(api)],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CommentsSection(entityType: 'finding', entityId: 'f1'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Komentar'), findsOneWidget);
    expect(find.text('Manager'), findsOneWidget);
    final body = tester.widget<RichText>(
      find
          .descendant(
            of: find.byKey(const Key('comment-c1')),
            matching: find.byType(RichText),
          )
          .last,
    );
    expect(body.text.toPlainText(), 'Halo @demo.capa.owner cek ini');
    final send = tester.widget<FilledButton>(
      find.byKey(const Key('comment-send-finding')),
    );
    expect(send.onPressed, isNull);
  });

  testWidgets('sends a new comment and refreshes list', (tester) async {
    final api = _FakeCommentApi([
      _comment(id: 'c1', body: 'Komentar pertama'),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [commentApiProvider.overrideWithValue(api)],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CommentsSection(entityType: 'finding', entityId: 'f1'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('comment-field-finding')),
      'Komentar baru @demo.capa.owner',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('comment-send-finding')));
    await tester.pumpAndSettle();

    expect(api.created, [
      (
        entityType: 'finding',
        entityId: 'f1',
        body: 'Komentar baru @demo.capa.owner',
      ),
    ]);
    final body = tester.widget<RichText>(
      find
          .descendant(
            of: find.byKey(const Key('comment-c2')),
            matching: find.byType(RichText),
          )
          .last,
    );
    expect(body.text.toPlainText(), 'Komentar baru @demo.capa.owner');
    final field = tester.widget<TextField>(
      find.byKey(const Key('comment-field-finding')),
    );
    expect(field.controller?.text, isEmpty);
  });
}
