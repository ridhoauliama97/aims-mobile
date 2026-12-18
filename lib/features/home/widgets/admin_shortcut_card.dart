import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../data/models/user_profile.dart';
import '../../auth/permissions.dart';

class AdminShortcutCard extends StatelessWidget {
  const AdminShortcutCard({super.key, required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    if (!profile.roles.contains('SYSTEM_ADMIN')) {
      return const SizedBox.shrink();
    }
    final canAdmin =
        can(profile, 'users:read') || can(profile, 'organization_units:read');
    if (!canAdmin) {
      return const SizedBox.shrink();
    }
    final shortcuts =
        <({String key, String label, IconData icon, String route})>[
          if (can(profile, 'users:read'))
            (
              key: 'admin-shortcut-users',
              label: 'Pengguna',
              icon: Icons.people_outline,
              route: '/admin?tab=users',
            ),
          if (can(profile, 'organization_units:read'))
            (
              key: 'admin-shortcut-units',
              label: 'Unit Organisasi',
              icon: Icons.account_tree_outlined,
              route: '/admin?tab=units',
            ),
          if (can(profile, 'findings:cancel') ||
              can(profile, 'corrective_actions:cancel'))
            (
              key: 'admin-shortcut-bulk',
              label: 'Aksi Massal',
              icon: Icons.checklist_outlined,
              route: '/capa/bulk-actions',
            ),
          if (can(profile, 'reports:read')) ...[
            (
              key: 'admin-shortcut-executive',
              label: 'Dashboard Eksekutif',
              icon: Icons.dashboard_outlined,
              route: '/reports/executive',
            ),
            (
              key: 'admin-shortcut-kpi',
              label: 'KPI & Rasio',
              icon: Icons.speed_outlined,
              route: '/reports/kpi',
            ),
          ],
        ];
    return IntrinsicHeight(
      child: Container(
        key: const Key('admin-shortcut-card'),
        decoration: BoxDecoration(
          color: AimsColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AimsColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: AimsColors.navy),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.admin_panel_settings_outlined,
                          color: AimsColors.navy,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mode Administrator',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                'Kelola pengguna dan unit, pantau operasional.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      key: const Key('admin-open-entry'),
                      onPressed: () => context.push<void>('/admin'),
                      icon: const Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 18,
                      ),
                      label: const Text('Buka Administrasi'),
                    ),
                    if (shortcuts.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final shortcut in shortcuts)
                            ActionChip(
                              key: Key(shortcut.key),
                              avatar: Icon(shortcut.icon, size: 16),
                              label: Text(shortcut.label),
                              visualDensity: VisualDensity.compact,
                              onPressed: () =>
                                  context.push<void>(shortcut.route),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
