import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:showcaseview/showcaseview.dart';

import '../../../app/theme.dart';
import '../../../core/http/app_failure.dart';
import '../../session/session_controller.dart';
import '../../tutorial/tutorial_content.dart';
import '../../tutorial/tutorial_controller.dart';
import '../../tutorial/tutorial_keys.dart';
import '../../tutorial/widgets/tutorial_card.dart';
import '../home_last_task.dart';
import '../home_providers.dart';
import 'home_last_task_card.dart';
import 'home_status_chart.dart';

class HomeHeader extends ConsumerWidget {
  const HomeHeader({
    super.key,
    this.subtitle = 'Ringkasan kerja lapangan.',
    this.now,
  });

  final String subtitle;
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final rawName = session is SessionAuthenticated
        ? session.profile.fullname
        : null;
    final name = rawName == null || rawName.trim().isEmpty
        ? 'Pengguna'
        : rawName;
    final dashboard = ref.watch(homeDashboardProvider);
    final keys = ref.watch(tutorialKeysProvider);
    final previousDay = previousWorkingDay(now ?? DateTime.now());
    final textTheme = Theme.of(context).textTheme;

    void next() => ShowcaseView.get().next();
    void skip() => ShowcaseView.get().dismiss();

    return _TutorialLauncher(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Welcome back!, $name', style: textTheme.headlineSmall),
            const SizedBox(height: 2),
            Text(subtitle, style: textTheme.bodySmall),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: AimsColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AimsColors.border),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: dashboard.hasError
                  ? _SummaryError(
                      error: dashboard.error!,
                      onRetry: () => ref.invalidate(homeDashboardProvider),
                    )
                  : dashboard.isLoading
                  ? const _LoadingSummary()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text('RINGKASAN', style: _kicker),
                            ),
                            IconButton(
                              tooltip: 'Muat ulang',
                              onPressed: () =>
                                  ref.invalidate(homeDashboardProvider),
                              icon: const Icon(
                                Icons.refresh,
                                size: 18,
                                color: AimsColors.muted,
                              ),
                            ),
                          ],
                        ),
                        Showcase.withWidget(
                          key: keys.chart,
                          container: TutorialCard(
                            step: tutorialSteps[1],
                            onNext: next,
                            onSkip: skip,
                          ),
                          targetShapeBorder: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                          ),
                          overlayColor: AimsColors.ink,
                          overlayOpacity: 0.72,
                          child: HomeStatusChart(
                            snapshots: dashboard.value ?? const [],
                            onRetry: () =>
                                ref.invalidate(homeDashboardProvider),
                          ),
                        ),
                        const Divider(height: 24),
                        Showcase.withWidget(
                          key: keys.lastTask,
                          container: TutorialCard(
                            step: tutorialSteps[2],
                            onNext: next,
                            onSkip: skip,
                          ),
                          targetShapeBorder: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                          ),
                          overlayColor: AimsColors.ink,
                          overlayOpacity: 0.72,
                          child: HomeLastTaskCard(
                            snapshots: dashboard.value ?? const [],
                            previousDay: previousDay,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorialLauncher extends ConsumerStatefulWidget {
  const _TutorialLauncher({required this.child});

  final Widget child;

  @override
  ConsumerState<_TutorialLauncher> createState() => _TutorialLauncherState();
}

class _TutorialLauncherState extends ConsumerState<_TutorialLauncher> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(tutorialControllerProvider.notifier).maybeStart();
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

const _kicker = TextStyle(
  fontFamily: 'Plus Jakarta Sans',
  fontSize: 11,
  fontWeight: FontWeight.w600,
  letterSpacing: 1.2,
  color: AimsColors.muted,
);

class _LoadingSummary extends StatelessWidget {
  const _LoadingSummary();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [Expanded(child: Text('RINGKASAN', style: _kicker))],
        ),
        const SizedBox(height: 12),
        for (var index = 0; index < 2; index++) ...[
          if (index > 0) const SizedBox(height: 8),
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: AimsColors.border.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ],
    );
  }
}

class _SummaryError extends StatelessWidget {
  const _SummaryError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is AppFailure
        ? (error as AppFailure).message
        : 'Ringkasan belum tersedia.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('RINGKASAN', style: _kicker),
        const SizedBox(height: 8),
        Text(
          message,
          style: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 12,
            color: AimsColors.muted,
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ],
    );
  }
}
