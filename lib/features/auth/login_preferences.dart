import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginPreferences {
  static const _lastNikKey = 'login.last_nik';

  Future<String?> lastNik() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastNikKey);
  }

  Future<void> saveLastNik(String nik) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastNikKey, nik);
  }
}

final loginPreferencesProvider = Provider<LoginPreferences>(
  (ref) => LoginPreferences(),
);
