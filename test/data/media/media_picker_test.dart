import 'dart:io';

import 'package:aims_mobile/data/media/media_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('finds and deletes a stored media file', () async {
    final dir = await Directory.systemTemp.createTemp('aims-media');
    addTearDown(() => dir.delete(recursive: true));
    final storage = MediaStorage(dir);
    final file = File('${dir.path}/media/x.jpg')
      ..createSync(recursive: true)
      ..writeAsBytesSync([1, 2, 3]);

    expect(await storage.file(file.path), isNotNull);

    await storage.delete(file.path);

    expect(await storage.file(file.path), isNull);
  });

  test('returns null for a missing file', () async {
    final dir = await Directory.systemTemp.createTemp('aims-media');
    addTearDown(() => dir.delete(recursive: true));
    final storage = MediaStorage(dir);

    expect(await storage.file('${dir.path}/media/missing.jpg'), isNull);
  });
}
