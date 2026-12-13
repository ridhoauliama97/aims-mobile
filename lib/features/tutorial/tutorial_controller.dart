import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:showcaseview/showcaseview.dart';

import '../home/module_access.dart';
import '../session/session_controller.dart';
import 'tutorial_keys.dart';
import 'tutorial_preferences.dart';

bool shouldAutoStart({required bool seen, required int moduleCount}) =>
    !seen && moduleCount > 0;

final tutorialControllerProvider = NotifierProvider<TutorialController, bool>(
  TutorialController.new,
);

class TutorialController extends Notifier<bool> {
  Timer? _timer;
  bool _pending = false;
  bool _replayRequested = false;

  @override
  bool build() {
    ref.watch(currentUserIdProvider);
    ref.onDispose(() => _timer?.cancel());
    _timer?.cancel();
    _pending = false;
    _replayRequested = false;
    return false;
  }

  Future<void> maybeStart() async {
    if (state || _pending) {
      return;
    }
    final userId = ref.read(currentUserIdProvider);
    if (userId == null || ref.read(accessibleModulesProvider).isEmpty) {
      _replayRequested = false;
      return;
    }
    final replaying = _replayRequested;
    _pending = true;
    _replayRequested = false;
    try {
      if (!replaying) {
        final seen = await ref.read(tutorialPreferencesProvider).isSeen(userId);
        if (!shouldAutoStart(
          seen: seen,
          moduleCount: ref.read(accessibleModulesProvider).length,
        )) {
          _pending = false;
          return;
        }
      }
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 2), () {
        _pending = false;
        if (!ref.mounted) {
          return;
        }
        final keys = ref.read(tutorialKeysProvider);
        state = true;
        ShowcaseView.get().startShowCase([
          keys.beranda,
          keys.chart,
          keys.lastTask,
          keys.laporan,
          keys.profil,
        ]);
      });
    } catch (_) {
      _pending = false;
    }
  }

  void replay() {
    _replayRequested = true;
    maybeStart();
  }

  Future<void> markSeen() async {
    _timer?.cancel();
    _pending = false;
    state = false;
    final userId = ref.read(currentUserIdProvider);
    if (userId != null) {
      await ref.read(tutorialPreferencesProvider).markSeen(userId);
    }
  }
}
