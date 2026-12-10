import 'dart:io';

import 'package:aims_mobile/core/storage/user_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('clear removes one user and keeps another', () async {
    final base = await Directory.systemTemp.createTemp('aims-users');
    addTearDown(() => base.delete(recursive: true));
    final storage = UserStorage(base);
    await storage.forUser('user-1').writeJson('outbox.json', {
      'ops': [1],
    });
    await storage.forUser('user-2').writeJson('outbox.json', {
      'ops': [2],
    });

    await storage.clear('user-1');

    expect(Directory('${base.path}/users/user-1').existsSync(), isFalse);
    expect(await storage.forUser('user-2').readJson('outbox.json'), isNotNull);
  });
}
