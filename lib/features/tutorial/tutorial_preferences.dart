import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TutorialPreferences {
  static String _key(String userId) => 'tutorial.seen.$userId';

  Future<bool> isSeen(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key(userId)) ?? false;
  }

  Future<void> markSeen(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key(userId), true);
  }
}

final tutorialPreferencesProvider = Provider<TutorialPreferences>(
  (ref) => TutorialPreferences(),
);
