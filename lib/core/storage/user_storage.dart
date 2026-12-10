import 'dart:io';

import 'package:path/path.dart' as p;

import 'local_store.dart';

class UserStorage {
  UserStorage(this.base);

  final Directory base;

  LocalStore forUser(String userId) {
    final directory = Directory(p.join(base.path, 'users', userId))
      ..createSync(recursive: true);
    return LocalStore(directory);
  }
}
