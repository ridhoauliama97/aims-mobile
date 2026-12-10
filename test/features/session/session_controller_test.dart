import 'package:aims_mobile/app/providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  ProviderContainer containerWith({
    required InMemorySessionStore store,
    required FakeAuthApi auth,
  }) {
    return ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        authApiProvider.overrideWithValue(auth),
      ],
    );
  }

  test('no cookie means unauthenticated', () async {
    final store = InMemorySessionStore();
    final container = containerWith(store: store, auth: FakeAuthApi());
    addTearDown(container.dispose);

    await container.read(sessionControllerProvider.notifier).restore();

    expect(container.read(sessionControllerProvider), isA<SessionUnauthenticated>());
  });

  test('valid cookie restores the profile and persists it', () async {
    final store = InMemorySessionStore(initialCookie: 'abc');
    final auth = FakeAuthApi()..profile = profileFixture;
    final container = containerWith(store: store, auth: auth);
    addTearDown(container.dispose);

    await container.read(sessionControllerProvider.notifier).restore();
    final state = container.read(sessionControllerProvider);

    expect(state, isA<SessionAuthenticated>());
    expect((state as SessionAuthenticated).profile.username, profileFixture.username);
    expect(await store.readProfile(), isNotNull);
  });

  test('network error with a cached profile restores offline', () async {
    final store = InMemorySessionStore(
      initialCookie: 'abc',
      initialProfile: profileFixture.toJson(),
    );
    final auth = FakeAuthApi()
      ..meError = const AppFailure(message: 'offline', isNetwork: true);
    final container = containerWith(store: store, auth: auth);
    addTearDown(container.dispose);

    await container.read(sessionControllerProvider.notifier).restore();
    final state = container.read(sessionControllerProvider);

    expect(state, isA<SessionAuthenticated>());
    expect((state as SessionAuthenticated).offline, isTrue);
  });

  test('401 clears the cookie and profile', () async {
    final store = InMemorySessionStore(
      initialCookie: 'abc',
      initialProfile: profileFixture.toJson(),
    );
    final auth = FakeAuthApi()
      ..meError = const AppFailure(
        message: 'Sesi berakhir. Silakan masuk lagi.',
        statusCode: 401,
        isUnauthorized: true,
      );
    final container = containerWith(store: store, auth: auth);
    addTearDown(container.dispose);

    await container.read(sessionControllerProvider.notifier).restore();

    expect(container.read(sessionControllerProvider), isA<SessionUnauthenticated>());
    expect(await store.readCookie(), isNull);
    expect(await store.readProfile(), isNull);
  });

  test('login stores the profile and authenticated state', () async {
    final store = InMemorySessionStore();
    final auth = FakeAuthApi()..profile = profileFixture;
    final container = containerWith(store: store, auth: auth);
    addTearDown(container.dispose);

    await container.read(sessionControllerProvider.notifier).login('1234', 'secret');

    expect(container.read(sessionControllerProvider), isA<SessionAuthenticated>());
    expect(await store.readProfile(), isNotNull);
    expect(auth.loginCalls, 1);
  });
}
