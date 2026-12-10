import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/data_providers.dart';
import '../session/session_controller.dart';

class ProfileState {
  const ProfileState({this.loggingOut = false});

  final bool loggingOut;
}

class ProfileController extends Notifier<ProfileState> {
  @override
  ProfileState build() => const ProfileState();

  Future<void> logout({required bool discardPending}) async {
    final userId = ref.read(currentUserIdProvider);
    state = const ProfileState(loggingOut: true);
    if (discardPending && userId != null) {
      await ref.read(userStorageProvider).clear(userId);
    }
    await ref.read(sessionControllerProvider.notifier).logout();
    state = const ProfileState();
  }
}

final profileControllerProvider = NotifierProvider<ProfileController, ProfileState>(
  ProfileController.new,
);
