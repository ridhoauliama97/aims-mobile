import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/audits/audit_detail_screen.dart';
import '../features/audits/audit_list_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/session/session_controller.dart';
import '../features/splash/splash_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  ref.listen<SessionState>(sessionControllerProvider, (previous, next) {
    refresh.value += 1;
  });

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionControllerProvider);
      final path = state.matchedLocation;
      if (session is SessionRestoring) {
        return path == '/splash' ? null : '/splash';
      }
      if (session is SessionUnauthenticated) {
        return path == '/login' ? null : '/login';
      }
      if (session is SessionAuthenticated && (path == '/splash' || path == '/login')) {
        return '/audits';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/audits', builder: (context, state) => const AuditListScreen()),
      GoRoute(
        path: '/audits/:planId',
        builder: (context, state) => AuditDetailScreen(
          planId: state.pathParameters['planId']!,
        ),
      ),
      GoRoute(
        path: '/executions/:executionId',
        builder: (context, state) => _ExecutionPlaceholder(
          executionId: state.pathParameters['executionId']!,
        ),
      ),
      GoRoute(path: '/profile', builder: (context, state) => const _ProfilePlaceholder()),
    ],
  );
});

class _ExecutionPlaceholder extends StatelessWidget {
  const _ExecutionPlaceholder({required this.executionId});

  final String executionId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checklist')),
      body: Center(child: Text('Checklist $executionId')),
    );
  }
}

class _ProfilePlaceholder extends StatelessWidget {
  const _ProfilePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: const Center(child: Text('Profil')),
    );
  }
}
