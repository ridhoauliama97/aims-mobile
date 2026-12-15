import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/core/storage/user_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('writes and reads json atomically', () async {
    final dir = await Directory.systemTemp.createTemp('aims-store');
    addTearDown(() => dir.delete(recursive: true));
    final store = LocalStore(dir);

    await store.writeJson('cache/list.json', {
      'items': [1, 2],
    });

    expect(await store.readJson('cache/list.json'), {
      'items': [1, 2],
    });
    expect(File('${dir.path}/cache/list.json.tmp').existsSync(), isFalse);
  });

  test('serializes concurrent writes to one file', () async {
    final dir = await Directory.systemTemp.createTemp('aims-store');
    addTearDown(() => dir.delete(recursive: true));
    final store = LocalStore(dir);

    await Future.wait([
      store.writeJson('cache/x.json', {'n': 1}),
      store.writeJson('cache/x.json', {'n': 2}),
      store.writeJson('cache/x.json', {'n': 3}),
    ]);

    final data = await store.readJson('cache/x.json');
    expect(data, isNotNull);
    expect([1, 2, 3], contains(data!['n']));
    expect(
      dir.listSync(recursive: true).where((entity) => entity.path.endsWith('.tmp')),
      isEmpty,
    );
  });

  test('returns null for a missing file', () async {
    final dir = await Directory.systemTemp.createTemp('aims-store');
    addTearDown(() => dir.delete(recursive: true));
    final store = LocalStore(dir);

    expect(await store.readJson('cache/missing.json'), isNull);
    expect(await store.readJsonList('cache/missing.json'), isNull);
  });

  test('read waits for a pending write to the same file', () async {
    final dir = await Directory.systemTemp.createTemp('aims-store-race');
    addTearDown(() => dir.delete(recursive: true));
    final store = LocalStore(dir);

    final write = store.writeJson('cache/race.json', {'n': 1});
    expect(await store.readJson('cache/race.json'), {'n': 1});
    await write;
  });

  test('delete is ordered after a pending write', () async {
    final dir = await Directory.systemTemp.createTemp('aims-store-delete');
    addTearDown(() => dir.delete(recursive: true));
    final store = LocalStore(dir);

    final write = store.writeJson('cache/delete-race.json', {'n': 1});
    final delete = store.delete('cache/delete-race.json');
    await Future.wait([write, delete]);
    expect(await store.readJson('cache/delete-race.json'), isNull);
  });

  test('keeps users isolated', () async {
    final base = await Directory.systemTemp.createTemp('aims-users');
    addTearDown(() => base.delete(recursive: true));
    final storage = UserStorage(base);
    final a = storage.forUser('user-a');
    final b = storage.forUser('user-b');

    await a.writeJson('outbox.json', {
      'ops': ['a'],
    });

    expect(await b.readJson('outbox.json'), isNull);
    expect((await a.readJson('outbox.json'))!['ops'], ['a']);
  });
}
