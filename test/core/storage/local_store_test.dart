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

  test('returns null for a missing file', () async {
    final dir = await Directory.systemTemp.createTemp('aims-store');
    addTearDown(() => dir.delete(recursive: true));
    final store = LocalStore(dir);

    expect(await store.readJson('cache/missing.json'), isNull);
    expect(await store.readJsonList('cache/missing.json'), isNull);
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
