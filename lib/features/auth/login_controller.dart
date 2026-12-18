import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/http/app_failure.dart';
import '../../data/models/user_profile.dart';
import '../session/session_controller.dart';
import 'login_preferences.dart';

class LoginState {
  const LoginState({this.loading = false, this.error, this.pendingProfile});

  final bool loading;
  final String? error;
  final UserProfile? pendingProfile;

  bool get busy => loading || pendingProfile != null;
}

class LoginController extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState();

  Future<void> submit(String username, String password) async {
    state = const LoginState(loading: true);
    try {
      final profile = await ref
          .read(sessionControllerProvider.notifier)
          .authenticateLogin(username, password);
      try {
        await ref.read(loginPreferencesProvider).saveLastNik(username);
      } catch (_) {
        // Remembering the NIK is best-effort; login already succeeded.
      }
      state = LoginState(pendingProfile: profile);
    } on AppFailure catch (failure) {
      state = LoginState(error: failure.message);
    } catch (_) {
      state = const LoginState(error: 'Terjadi kesalahan. Coba lagi.');
    }
  }

  void completeLogin() {
    final profile = state.pendingProfile;
    if (profile == null) {
      return;
    }
    state = const LoginState();
    ref.read(sessionControllerProvider.notifier).completeLogin(profile);
  }

  void cancelPending() {
    if (state.pendingProfile != null) {
      state = const LoginState();
    }
  }
}

final loginControllerProvider = NotifierProvider<LoginController, LoginState>(
  LoginController.new,
);
