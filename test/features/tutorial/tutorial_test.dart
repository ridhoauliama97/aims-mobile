import 'package:aims_mobile/features/tutorial/tutorial_controller.dart';
import 'package:aims_mobile/features/tutorial/tutorial_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('auto-start only for unseen users with at least one module', () {
    expect(shouldAutoStart(seen: false, moduleCount: 1), isTrue);
    expect(shouldAutoStart(seen: true, moduleCount: 1), isFalse);
    expect(shouldAutoStart(seen: false, moduleCount: 0), isFalse);
  });

  test('seen flag is per user', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = TutorialPreferences();
    expect(await prefs.isSeen('u1'), isFalse);
    await prefs.markSeen('u1');
    expect(await prefs.isSeen('u1'), isTrue);
    expect(await prefs.isSeen('u2'), isFalse);
  });
}
