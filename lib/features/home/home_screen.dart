import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../session/session_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final rawName = session is SessionAuthenticated ? session.profile.fullname : null;
    final name = rawName == null || rawName.trim().isEmpty ? 'Pengguna' : rawName;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AIMS'),
        actions: [
          IconButton(
            tooltip: 'Profil',
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          Text('Halo, $name', style: textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text('Pilih modul kerja lapangan.', style: textTheme.bodySmall),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: _ModuleCard(
                      title: 'Audit Internal',
                      description: 'Checklist, temuan, dan submit',
                      icon: Icons.fact_check_outlined,
                      enabled: true,
                      onTap: () => context.push('/audits'),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _ModuleCard(
                      title: '5S',
                      description: 'Patroli dan penilaian 5S',
                      icon: Icons.grid_view_outlined,
                      enabled: true,
                      onTap: () => context.push('/five-s'),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _ModuleCard(
                      title: 'P3',
                      description: 'Penilaian pemimpin lapangan',
                      icon: Icons.insights_outlined,
                      enabled: true,
                      onTap: () => context.push('/p3'),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: const _ModuleCard(
                      title: 'CAPA',
                      description: 'Tindak lanjut temuan',
                      icon: Icons.assignment_turned_in_outlined,
                      enabled: false,
                      badge: 'Segera',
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
    this.badge,
    this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool enabled;
  final String? badge;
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
                      if (badge != null)
                        Flexible(child: _Badge(label: badge!))
                      else if (enabled)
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

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AimsColors.muted.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AimsColors.muted.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Barlow',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AimsColors.muted,
        ),
      ),
    );
  }
}
