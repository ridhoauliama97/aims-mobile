import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/tutorial/tutorial_keys.dart';
import 'theme.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keys = ref.watch(tutorialKeysProvider);
    return Scaffold(
      body: shell,
      bottomNavigationBar: _AimsBottomBar(shell: shell, keys: keys),
    );
  }
}

class _AimsBottomBar extends StatelessWidget {
  const _AimsBottomBar({required this.shell, required this.keys});

  final StatefulNavigationShell shell;
  final TutorialKeys keys;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        label: 'Beranda',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
        key: keys.beranda,
      ),
      (
        label: 'Laporan',
        icon: Icons.bar_chart_outlined,
        selectedIcon: Icons.bar_chart,
        key: keys.laporan,
      ),
      (
        label: 'Profil',
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
        key: keys.profil,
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
                child: KeyedSubtree(
                  key: items[index].key,
                  child: _BottomBarItem(
                    label: items[index].label,
                    icon: items[index].icon,
                    selectedIcon: items[index].selectedIcon,
                    active: shell.currentIndex == index,
                    onTap: () => shell.goBranch(
                      index,
                      initialLocation: index == shell.currentIndex,
                    ),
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
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool active;
  final VoidCallback onTap;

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
                  Icon(active ? selectedIcon : icon, size: 22, color: color),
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
