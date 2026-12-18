import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/http/app_failure.dart';
import '../../data/models/user_profile.dart';

sealed class SessionState {
  const SessionState();
}

class SessionRestoring extends SessionState {
  const SessionRestoring();
}

class SessionAuthenticated extends SessionState {
  const SessionAuthenticated({required this.profile, this.offline = false});

  final UserProfile profile;
  final bool offline;
}

class SessionUnauthenticated extends SessionState {
  const SessionUnauthenticated({this.message});

  final String? message;
}

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() {
    ref.read(sessionInterceptorProvider).onUnauthorized = forceLogout;
    return const SessionRestoring();
  }

  Future<void> restore() async {
    state = const SessionRestoring();
    final store = ref.read(sessionStoreProvider);
    final cookie = await store.readCookie();
    if (cookie == null) {
      state = const SessionUnauthenticated();
      return;
    }

    final interceptor = ref.read(sessionInterceptorProvider);
    interceptor.setToken(cookie);
    try {
      final profile = await mapDioFailure(() => ref.read(authApiProvider).me());
      await store.writeProfile(profile.toJson());
      state = SessionAuthenticated(profile: profile);
    } on AppFailure catch (failure) {
      if (failure.isUnauthorized) {
        await store.clearCookie();
        await store.clearProfile();
        interceptor.setToken(null);
        state = const SessionUnauthenticated(
          message: 'Sesi berakhir. Silakan masuk lagi.',
        );
        return;
      }
      await _restoreOffline(failure.message);
    } catch (_) {
      await _restoreOffline('Tidak dapat terhubung ke server.');
    }
  }

  Future<UserProfile> authenticateLogin(
    String username,
    String password,
  ) async {
    try {
      await mapDioFailure(
        () => ref.read(authApiProvider).login(username, password),
      );
      final profile = await mapDioFailure(() => ref.read(authApiProvider).me());
      await ref.read(sessionStoreProvider).writeProfile(profile.toJson());
      return profile;
    } on AppFailure {
      rethrow;
    }
  }

  void completeLogin(UserProfile profile) {
    state = SessionAuthenticated(profile: profile);
  }

  Future<void> login(String username, String password) async {
    final profile = await authenticateLogin(username, password);
    completeLogin(profile);
  }

  Future<void> logout() async {
    try {
      await ref.read(authApiProvider).logout();
    } catch (_) {
      // The local session is cleared even when the server is unreachable.
    }
    ref.read(sessionInterceptorProvider).setToken(null);
    final store = ref.read(sessionStoreProvider);
    await store.clearCookie();
    await store.clearProfile();
    state = const SessionUnauthenticated();
  }

  void forceLogout() {
    ref.read(sessionInterceptorProvider).setToken(null);
    unawaited(ref.read(sessionStoreProvider).clearCookie());
    unawaited(ref.read(sessionStoreProvider).clearProfile());
    state = const SessionUnauthenticated(
      message: 'Sesi berakhir. Silakan masuk lagi.',
    );
  }

  Future<void> _restoreOffline(String message) async {
    final cached = await ref.read(sessionStoreProvider).readProfile();
    if (cached == null) {
      state = SessionUnauthenticated(message: message);
      return;
    }
    state = SessionAuthenticated(
      profile: UserProfile.fromJson(cached),
      offline: true,
    );
  }
}

final sessionControllerProvider =
    NotifierProvider<SessionController, SessionState>(SessionController.new);

final currentUserProfileProvider = Provider<UserProfile?>((ref) {
  final session = ref.watch(sessionControllerProvider);
  return session is SessionAuthenticated ? session.profile : null;
});

final currentUserIdProvider = Provider<String?>(
  (ref) => ref.watch(currentUserProfileProvider)?.id,
);
