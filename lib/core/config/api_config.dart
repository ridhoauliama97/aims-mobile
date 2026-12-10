abstract final class ApiConfig {
  static const _defined = String.fromEnvironment('API_BASE_URL');
  static const _fallback = 'http://10.0.2.2:4000';
  static const _isRelease = bool.fromEnvironment('dart.vm.product');

  static String get baseUrl {
    if (_defined.isNotEmpty) {
      return _defined;
    }
    if (_isRelease) {
      throw StateError('API_BASE_URL must be provided with --dart-define for release builds.');
    }
    return _fallback;
  }
}
