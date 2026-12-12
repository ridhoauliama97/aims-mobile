import 'package:aims_mobile/app/data_providers.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/fixtures.dart';

class _MutableSession extends SessionController {
  _MutableSession(this.initial);

  final SessionState initial;

  @override
  SessionState build() => initial;

  void set(SessionState next) => state = next;
}

void main() {
  test('lookup cache resets when the user changes', () async {
    final api = FakeLookupApi()
      ..organizationUnitsResult = {'u1': 'Internal Audit'};
    final session = _MutableSession(
      SessionAuthenticated(profile: profileFixture),
    );
    final container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWith(() => session),
        lookupApiProvider.overrideWithValue(api),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      organizationUnitsProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);

    expect(await container.read(organizationUnitsProvider.future), {
      'u1': 'Internal Audit',
    });
    expect(api.organizationUnitCalls, 1);

    session.set(const SessionUnauthenticated());
    await Future<void>.delayed(Duration.zero);

    expect(await container.read(organizationUnitsProvider.future), {
      'u1': 'Internal Audit',
    });
    expect(api.organizationUnitCalls, 2);
  });
}
