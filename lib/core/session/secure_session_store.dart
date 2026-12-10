import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'session_store.dart';

class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _cookieKey = 'aims_session';
  static const _profileKey = 'aims_profile';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readCookie() => _storage.read(key: _cookieKey);

  @override
  Future<void> writeCookie(String value) => _storage.write(key: _cookieKey, value: value);

  @override
  Future<void> clearCookie() => _storage.delete(key: _cookieKey);

  @override
  Future<Map<String, dynamic>?> readProfile() async {
    final raw = await _storage.read(key: _profileKey);
    if (raw == null) {
      return null;
    }
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  @override
  Future<void> writeProfile(Map<String, dynamic> json) =>
      _storage.write(key: _profileKey, value: jsonEncode(json));

  @override
  Future<void> clearProfile() => _storage.delete(key: _profileKey);
}
