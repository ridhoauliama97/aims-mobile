import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../session/session_controller.dart';
import 'module_access.dart';

const _modules = [
  (
    module: MobileModule.audit,
    title: 'Audit Internal',
    description: 'Checklist, temuan, dan submit',
    icon: Icons.fact_check_outlined,
  ),
  (
    module: MobileModule.fiveS,
    title: '5S',
    description: 'Patroli dan penilaian 5S',
    icon: Icons.grid_view_outlined,
  ),
  (
    module: MobileModule.p3,
    title: 'P3',
    description: 'Penilaian pemimpin lapangan',
    icon: Icons.insights_outlined,
  ),
  (
    module: MobileModule.capa,
    title: 'CAPA',
    description: 'Tindak lanjut temuan',
    icon: Icons.assignment_turned_in_outlined,
  ),
];

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final rawName = session is SessionAuthenticated
        ? session.profile.fullname
        : null;
    final name = rawName == null || rawName.trim().isEmpty
        ? 'Pengguna'
        : rawName;
    final modules = ref.watch(accessibleModulesProvider);
    final visible = [
      for (final entry in _modules)
        if (modules.contains(entry.module)) entry,
    ];
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('AIMS')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          Text('Halo, $name', style: textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text('Pilih modul kerja lapangan.', style: textTheme.bodySmall),
          const SizedBox(height: 20),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Tidak ada modul untuk peran Anda.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final entry in visible)
                      SizedBox(
                        width: cardWidth,
                        child: _ModuleCard(
                          title: entry.title,
                          description: entry.description,
                          icon: entry.icon,
                          enabled: true,
                          onTap: () => context.push(entry.module.route),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.enabled,
    this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = enabled ? AimsColors.blue : AimsColors.muted;

    return Semantics(
      button: true,
      enabled: enabled,
      label: '$title. $description',
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Material(
          color: AimsColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AimsColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, size: 24, color: accent),
                      ),
                      const Spacer(),
                      if (enabled)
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
      ),
    );
  }
}
