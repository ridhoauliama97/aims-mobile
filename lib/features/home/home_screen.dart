import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../session/session_controller.dart';
import 'audit_home_screen.dart';
import 'home_personal.dart';
import 'home_providers.dart';
import 'module_access.dart';
import 'widgets/admin_shortcut_card.dart';
import 'widgets/home_header.dart';
import 'widgets/home_universal.dart';

const _modules = [
  (
    module: MobileModule.audit,
    title: 'Audit Internal',
    description: 'Checklist, temuan, dan submit',
  ),
  (
    module: MobileModule.fiveS,
    title: '5S',
    description: 'Patroli dan penilaian 5S',
  ),
  (
    module: MobileModule.p3,
    title: 'P3',
    description: 'Penilaian pemimpin lapangan',
  ),
  (
    module: MobileModule.capa,
    title: 'CAPA',
    description: 'Tindak lanjut temuan',
  ),
];

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = ref.watch(accessibleModulesProvider);
    if (modules.length == 1 && modules.single == MobileModule.audit) {
      return const AuditHomeScreen();
    }
    final visible = [
      for (final entry in _modules)
        if (modules.contains(entry.module)) entry,
    ];
    final dashboard = ref.watch(homeDashboardProvider).value ?? const [];
    final profile = switch (ref.watch(sessionControllerProvider)) {
      SessionAuthenticated(:final profile) => profile,
      _ => null,
    };
    final singleModuleFallback = modules.length == 1 &&
        (modules.single == MobileModule.fiveS ||
            modules.single == MobileModule.p3);
    final fallbackTaskCount = singleModuleFallback
        ? dashboard
              .expand((snapshot) => snapshot.tasks)
              .where((task) => !_terminalStatuses.contains(task.status))
              .length
        : 0;

    bool canAct(MobileModule module) {
      final roles = profile?.roles ?? const <String>{};
      if (roles.contains('SYSTEM_ADMIN')) {
        return true;
      }
      return switch (module) {
        MobileModule.audit =>
          roles.contains('AUDIT_MANAGER') || roles.contains('AUDIT_VERIFIER'),
        MobileModule.fiveS => roles.contains('FIVE_S_COORDINATOR'),
        MobileModule.p3 =>
          roles.contains('P3_COORDINATOR') || roles.contains('P3_VERIFIER'),
        MobileModule.capa =>
          roles.contains('CAPA_VERIFIER') || roles.contains('AUDITOR'),
      };
    }

    int pendingCount(MobileModule module) {
      final pending = switch (module) {
        MobileModule.audit => const {'completed'},
        MobileModule.fiveS => const {'score_calculation'},
        MobileModule.p3 => const {'submitted'},
        MobileModule.capa => const {'submitted_for_verification'},
      };
      return dashboard
          .where((snapshot) => snapshot.module == module)
          .expand((snapshot) => snapshot.tasks)
          .where((task) => pending.contains(task.status))
          .length;
    }

    return Scaffold(
      appBar: AppBar(title: Text(modules.length == 1 ? 'Beranda' : 'AIMS')),
      body: visible.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Tidak ada modul untuk peran Anda.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: EdgeInsets.zero,
              children: [
                if (profile != null &&
                    profile.roles.contains('SYSTEM_ADMIN'))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: AdminShortcutCard(profile: profile),
                  ),
                const HomeHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    'Pilih modul kerja lapangan',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = (constraints.maxWidth - 12) / 2;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (var index = 0; index < visible.length; index++)
                            SizedBox(
                              width: cardWidth,
                              child: _ModuleCard(
                                index: index + 1,
                                title: visible[index].title,
                                description: visible[index].description,
                                badgeCount: canAct(visible[index].module)
                                    ? pendingCount(visible[index].module)
                                    : 0,
                                onTap: () async {
                                  final label = visible[index].title;
                                  final route = visible[index].module.route;
                                  await ref
                                      .read(homePersonalProvider.notifier)
                                      .recordRecent(label, route);
                                  if (!context.mounted) {
                                    return;
                                  }
                                  await context.push(route);
                                  ref.invalidate(homeDashboardProvider);
                                  ref.invalidate(homeWorkProvider);
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: HomeUniversalSections(
                    fallbackTaskCount: fallbackTaskCount,
                    onReturned: () async {
                      ref.invalidate(homeDashboardProvider);
                      ref.invalidate(homeWorkProvider);
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

const _terminalStatuses = {
  'completed',
  'closed',
  'cancelled',
  'gap_evaluated',
};

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.index,
    required this.title,
    required this.description,
    required this.onTap,
    this.badgeCount = 0,
  });

  final int index;
  final String title;
  final String description;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$title. $description',
      child: Material(
        color: AimsColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AimsColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      index.toString().padLeft(2, '0'),
                      style: textTheme.labelSmall,
                    ),
                    const Spacer(),
                    if (badgeCount > 0) ...[
                      Container(
                        key: ValueKey('module-badge-$title'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AimsColors.pending,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$badgeCount',
                          style: const TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    const Icon(
                      Icons.arrow_forward_ios,
                      size: 14,
                      color: AimsColors.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
