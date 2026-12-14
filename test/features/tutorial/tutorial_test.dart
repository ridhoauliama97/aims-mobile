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

  test('seen flag is stored once for the app', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = TutorialPreferences();
    expect(await prefs.isSeen(), isFalse);
    await prefs.markSeen();
    expect(await prefs.isSeen(), isTrue);
  });
}
