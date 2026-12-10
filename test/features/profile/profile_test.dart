import 'dart:io';
import 'dart:typed_data';

import 'package:aims_mobile/app/providers.dart';
import 'package:aims_mobile/core/storage/user_storage.dart';
import 'package:aims_mobile/features/profile/profile_controller.dart';
import 'package:aims_mobile/features/profile/profile_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  late Directory temp;
  late InMemorySessionStore store;
  late FakeAuthApi auth;
  late ProviderContainer container;
  late UserStorage storage;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('aims-profile');
    store = InMemorySessionStore();
    auth = FakeAuthApi()..profile = profileFixture;
    storage = UserStorage(temp);
    container = ProviderContainer(
      overrides: [
        appSupportDirProvider.overrideWithValue(temp),
        sessionStoreProvider.overrideWithValue(store),
        authApiProvider.overrideWithValue(auth),
      ],
    );
    await container.read(sessionControllerProvider.notifier).login('1234', 'secret');
  });

  tearDown(() async {
    container.dispose();
    await temp.delete(recursive: true);
  });

  test('two users have separate cache and outbox directories', () async {
    await storage.forUser('user-a').writeJson('outbox.json', {
      'ops': ['a'],
    });
    await storage.forUser('user-b').writeJson('outbox.json', {
      'ops': ['b'],
    });

    expect((await storage.forUser('user-a').readJson('outbox.json'))!['ops'], ['a']);
    expect((await storage.forUser('user-b').readJson('outbox.json'))!['ops'], ['b']);
  });

  test('logging out keeps the current user outbox on disk', () async {
    final userDir = Directory('${temp.path}/users/user-1')..createSync(recursive: true);
    final outbox = File('${userDir.path}/outbox.json')..writeAsStringSync('{"ops":[]}');

    await container
        .read(profileControllerProvider.notifier)
        .logout(discardPending: false);

    expect(outbox.existsSync(), isTrue);
    expect(container.read(sessionControllerProvider), isA<SessionUnauthenticated>());
  });

  test('the avatar follows the current user', () async {
    auth.avatarBytes = Uint8List.fromList([1]);
    expect(await container.read(avatarProvider.future), [1]);

    await container
        .read(profileControllerProvider.notifier)
        .logout(discardPending: false);
    auth.profile = secondProfileFixture;
    auth.avatarBytes = Uint8List.fromList([2]);
    await container.read(sessionControllerProvider.notifier).login('5678', 'secret');

    expect(await container.read(avatarProvider.future), [2]);
  });

  test('discardPending removes only the current user data', () async {
    final current = Directory('${temp.path}/users/user-1')..createSync(recursive: true);
    final other = Directory('${temp.path}/users/user-2')..createSync(recursive: true);
    File('${current.path}/outbox.json').writeAsStringSync('{}');
    File('${other.path}/outbox.json').writeAsStringSync('{}');

    await container
        .read(profileControllerProvider.notifier)
        .logout(discardPending: true);

    expect(current.existsSync(), isFalse);
    expect(other.existsSync(), isTrue);
  });
}
