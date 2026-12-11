import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;

class MediaStorage {
  MediaStorage(this.root);

  final Directory root;

  Directory get _mediaDir =>
      Directory(p.join(root.path, 'media'))..createSync(recursive: true);

  Future<File> save(
    File source, {
    required String itemId,
    String prefix = 'audit',
  }) async {
    final target = File(
      p.join(
        _mediaDir.path,
        '$prefix-$itemId-${DateTime.now().millisecondsSinceEpoch}.jpg',
      ),
    );
    final compressed = await FlutterImageCompress.compressAndGetFile(
      source.path,
      target.path,
      minWidth: 1600,
      minHeight: 1600,
      quality: 80,
      format: CompressFormat.jpeg,
    );
    if (compressed == null) {
      await source.copy(target.path);
      return target;
    }
    return File(compressed.path);
  }

  Future<File?> file(String path) async {
    final target = File(path);
    return await target.exists() ? target : null;
  }

  Future<void> delete(String path) async {
    final target = File(path);
    if (await target.exists()) {
      await target.delete();
    }
  }
}
