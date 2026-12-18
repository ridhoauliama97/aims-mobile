import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:showcaseview/showcaseview.dart';

import '../core/widgets/notification_badge.dart';
import '../features/home/home_providers.dart';
import '../features/tutorial/tutorial_content.dart';
import '../features/tutorial/tutorial_controller.dart';
import '../features/tutorial/tutorial_keys.dart';
import '../features/tutorial/widgets/tutorial_card.dart';
import 'data_providers.dart';
import 'theme.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late final ShowcaseView _showcase;

  @override
  void initState() {
    super.initState();
    _showcase = ShowcaseView.register(
      onFinish: _markSeen,
      onDismiss: (_) => _markSeen(),
      overlayColor: AimsColors.ink,
      overlayOpacity: 0.72,
      disableScaleAnimation: true,
      disableMovingAnimation: true,
      skipIfTargetNotPresent: true,
    );
  }

  void _markSeen() {
    if (!mounted) {
      return;
    }
    ref.read(tutorialControllerProvider.notifier).markSeen();
  }

  @override
  void dispose() {
    _showcase.unregister();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keys = ref.watch(tutorialKeysProvider);
    return Scaffold(
      body: widget.shell,
      bottomNavigationBar: _AimsBottomBar(shell: widget.shell, keys: keys),
    );
  }
}

class _AimsBottomBar extends ConsumerWidget {
  const _AimsBottomBar({required this.shell, required this.keys});

  final StatefulNavigationShell shell;
  final TutorialKeys keys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadNotifications =
        ref.watch(notificationSummaryProvider).value?.unreadCount ?? 0;
    final items = [
      (
        label: 'Beranda',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
        key: keys.beranda,
        step: tutorialSteps[0],
        badgeCount: 0,
        badgeKey: null,
      ),
      (
        label: 'Laporan',
        icon: Icons.bar_chart_outlined,
        selectedIcon: Icons.bar_chart,
        key: keys.laporan,
        step: tutorialSteps[3],
        badgeCount: 0,
        badgeKey: null,
      ),
      (
        label: 'Profil',
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
        key: keys.profil,
        step: tutorialSteps[4],
        badgeCount: unreadNotifications,
        badgeKey: const Key('profile-tab-notifications-badge'),
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AimsColors.surface,
        border: Border(top: BorderSide(color: AimsColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var index = 0; index < items.length; index++)
              Expanded(
                child: Showcase.withWidget(
                  key: items[index].key,
                  container: TutorialCard(
                    step: items[index].step,
                    onNext: () => ShowcaseView.get().next(),
                    onSkip: () => ShowcaseView.get().dismiss(),
                  ),
                  targetShapeBorder: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  overlayColor: AimsColors.ink,
                  overlayOpacity: 0.72,
                  child: _BottomBarItem(
                    label: items[index].label,
                    icon: items[index].icon,
                    selectedIcon: items[index].selectedIcon,
                    active: shell.currentIndex == index,
                    badgeCount: items[index].badgeCount,
                    badgeKey: items[index].badgeKey,
                    onTap: () {
                      if (index == 0) {
                        ref.invalidate(homeDashboardProvider);
                        ref.invalidate(homeWorkProvider);
                      }
                      shell.goBranch(
                        index,
                        initialLocation: index == shell.currentIndex,
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BottomBarItem extends StatelessWidget {
  const _BottomBarItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.active,
    required this.onTap,
    this.badgeCount = 0,
    this.badgeKey,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool active;
  final VoidCallback onTap;
  final int badgeCount;
  final Key? badgeKey;

  @override
  Widget build(BuildContext context) {
    final color = active ? AimsColors.navy : AimsColors.muted;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 64,
        child: Stack(
          children: [
            if (active)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 24,
                    height: 2,
                    color: AimsColors.navy,
                  ),
                ),
              ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 44,
                    height: 24,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          active ? selectedIcon : icon,
                          size: 22,
                          color: color,
                        ),
                        if (badgeCount > 0)
                          Positioned(
                            right: 0,
                            top: -2,
                            child: NotificationCountBadge(
                              key: badgeKey,
                              count: badgeCount,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: color,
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
