import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/data/models/user_profile.dart';
import 'package:aims_mobile/data/repositories/home_repository.dart';
import 'package:aims_mobile/features/home/home_providers.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _SwitchableSessionController extends SessionController {
  _SwitchableSessionController(this.start);

  final SessionState start;

  @override
  SessionState build() => start;

  void switchUser(UserProfile profile) {
    state = SessionAuthenticated(profile: profile);
  }
}

Map<String, dynamic> _payload(String code) => {
  'audit': {
    'summary': {'todo': 1, 'waiting': 0, 'overdue': 0, 'total': 1},
    'items': [
      {
        'id': 'a-$code',
        'code': code,
        'title': 'Audit $code',
        'status': 'scheduled',
        'due_date': null,
        'overdue': false,
        'next_action': 'Submit',
        'bucket': 'todo',
        'href': '/audit/plans/a-$code',
      },
    ],
  },
};

void main() {
  test('refetches audit home when the signed-in user changes', () async {
    final api = FakeHomeApi()..myWorkResult = _payload('AP-1');
    final session = _SwitchableSessionController(
      SessionAuthenticated(profile: profileWith(id: 'user-a')),
    );
    final container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWith(() => session),
        homeRepositoryProvider.overrideWithValue(HomeRepository(api)),
      ],
    );
    addTearDown(container.dispose);

    final first = await container.read(auditHomeProvider.future);
    expect(first.items.single.code, 'AP-1');
    expect(api.myWorkCalls, 1);

    api.myWorkResult = _payload('AP-2');
    session.switchUser(profileWith(id: 'user-b'));

    final second = await container.read(auditHomeProvider.future);
    expect(second.items.single.code, 'AP-2');
    expect(api.myWorkCalls, 2);
  });
}
