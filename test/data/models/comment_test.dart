import 'package:aims_mobile/data/models/comment.dart';
import 'package:aims_mobile/data/models/notification.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses entity comment', () {
    final comment = EntityComment.fromJson({
      'id': 'c1',
      'entity_type': 'finding',
      'entity_id': 'f1',
      'body': 'Halo @demo.capa.owner',
      'author_user_id': 'u1',
      'author_name': 'Manager Audit',
      'author_username': 'demo.audit.manager',
      'created_at': '2026-12-17T07:00:00.000Z',
    });
    expect(comment.id, 'c1');
    expect(comment.entityType, 'finding');
    expect(comment.authorName, 'Manager Audit');
    expect(comment.authorUsername, 'demo.audit.manager');
    expect(comment.createdAt, DateTime.utc(2026, 12, 17, 7));
  });

  test('maps notification source to mobile route', () {
    expect(
      routeForNotificationSource('finding', 'f1'),
      '/capa/findings/f1',
    );
    expect(
      routeForNotificationSource('corrective_action', 'c1'),
      '/capa/c1',
    );
    expect(routeForNotificationSource('audit_plan', 'a1'), '/audits/a1');
    expect(
      routeForNotificationSource('five_s_schedule', 's1'),
      '/five-s/schedules/s1',
    );
    expect(
      routeForNotificationSource('p3_schedule', 'p1'),
      '/p3/schedules/p1',
    );
    expect(routeForNotificationSource('finding', null), isNull);
    expect(routeForNotificationSource('unknown', 'x1'), isNull);
  });
}
