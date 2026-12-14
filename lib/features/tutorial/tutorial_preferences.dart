import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TutorialPreferences {
  static const _key = 'tutorial.seen';

  Future<bool> isSeen() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_key) ?? false) {
      return true;
    }
    final legacySeen = prefs
        .getKeys()
        .any((key) => key.startsWith('tutorial.seen.'));
    if (legacySeen) {
      await prefs.setBool(_key, true);
    }
    return legacySeen;
  }

  Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }
}

final tutorialPreferencesProvider = Provider<TutorialPreferences>(
  (ref) => TutorialPreferences(),
);
