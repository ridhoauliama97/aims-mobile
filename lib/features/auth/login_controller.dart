import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/http/app_failure.dart';
import '../session/session_controller.dart';
import 'login_preferences.dart';

class LoginState {
  const LoginState({this.loading = false, this.error});

  final bool loading;
  final String? error;
}

class LoginController extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState();

  Future<void> submit(String username, String password) async {
    state = const LoginState(loading: true);
    try {
      await ref.read(sessionControllerProvider.notifier).login(username, password);
      try {
        await ref.read(loginPreferencesProvider).saveLastNik(username);
      } catch (_) {
        // Remembering the NIK is best-effort; login already succeeded.
      }
      state = const LoginState();
    } on AppFailure catch (failure) {
      state = LoginState(error: failure.message);
    } catch (_) {
      state = const LoginState(error: 'Terjadi kesalahan. Coba lagi.');
    }
  }
}

final loginControllerProvider = NotifierProvider<LoginController, LoginState>(
  LoginController.new,
);
