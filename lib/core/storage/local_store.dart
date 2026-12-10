import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

class LocalStore {
  LocalStore(this.root);

  final Directory root;

  File file(String relativePath) => File(p.join(root.path, relativePath));

  Future<Map<String, dynamic>?> readJson(String relativePath) async {
    final target = file(relativePath);
    if (!await target.exists()) {
      return null;
    }
    final decoded = jsonDecode(await target.readAsString());
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  Future<List<dynamic>?> readJsonList(String relativePath) async {
    final target = file(relativePath);
    if (!await target.exists()) {
      return null;
    }
    final decoded = jsonDecode(await target.readAsString());
    return decoded is List ? decoded : null;
  }

  Future<void> writeJson(String relativePath, Object value) async {
    final target = file(relativePath);
    await target.parent.create(recursive: true);
    final temp = File('${target.path}.tmp');
    await temp.writeAsString(jsonEncode(value), flush: true);
    // shortcut: Windows rename cannot replace an existing file, so delete first; revisit if atomicity becomes critical.
    if (await target.exists()) {
      await target.delete();
    }
    await temp.rename(target.path);
  }

  Future<void> delete(String relativePath) async {
    final target = file(relativePath);
    if (await target.exists()) {
      await target.delete();
    }
  }
}
