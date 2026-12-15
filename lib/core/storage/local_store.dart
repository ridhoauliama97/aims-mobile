import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

class LocalStore {
  LocalStore(this.root);

  final Directory root;
  static final Map<String, Future<void>> _writes = {};

  File file(String relativePath) => File(p.join(root.path, relativePath));

  Future<Map<String, dynamic>?> readJson(String relativePath) async {
    final target = file(relativePath);
    await _writes[target.path];
    if (!await target.exists()) {
      return null;
    }
    final decoded = jsonDecode(await target.readAsString());
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  Future<List<dynamic>?> readJsonList(String relativePath) async {
    final target = file(relativePath);
    await _writes[target.path];
    if (!await target.exists()) {
      return null;
    }
    final decoded = jsonDecode(await target.readAsString());
    return decoded is List ? decoded : null;
  }

  Future<void> writeJson(String relativePath, Object value) {
    final target = file(relativePath);
    final key = target.path;
    final previous = _writes[key] ?? Future<void>.value();
    final next = previous
        .catchError((Object _) {})
        .then((_) => _write(target, value));
    _writes[key] = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<void> _write(File target, Object value) async {
    await target.parent.create(recursive: true);
    final temp = File('${target.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
    await temp.writeAsString(jsonEncode(value), flush: true);
    // On Android/Unix rename replaces atomically; Windows needs delete-first.
    if (Platform.isWindows && await target.exists()) {
      await target.delete();
    }
    await temp.rename(target.path);
  }

  Future<void> delete(String relativePath) {
    final target = file(relativePath);
    final key = target.path;
    final previous = _writes[key] ?? Future<void>.value();
    final next = previous.catchError((Object _) {}).then((_) async {
      if (await target.exists()) {
        await target.delete();
      }
    });
    _writes[key] = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }
}
