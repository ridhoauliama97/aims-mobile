import 'dart:io';

import 'package:image_picker/image_picker.dart';

abstract interface class MediaPicker {
  Future<File?> camera();

  Future<File?> gallery();
}

class ImagePickerMediaPicker implements MediaPicker {
  ImagePickerMediaPicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<File?> camera() => _pick(ImageSource.camera);

  @override
  Future<File?> gallery() => _pick(ImageSource.gallery);

  Future<File?> _pick(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 2000,
      imageQuality: 90,
    );
    return picked == null ? null : File(picked.path);
  }
}
