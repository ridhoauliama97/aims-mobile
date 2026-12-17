import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/config/api_config.dart';
import '../../core/widgets/notification_badge.dart';
import '../../data/outbox/sync_engine.dart';
import '../auth/permissions.dart';
import '../home/module_access.dart';
import '../session/session_controller.dart';
import '../sync/sync_controller.dart';
import '../tutorial/tutorial_controller.dart';
import 'profile_controller.dart';

final avatarProvider = FutureProvider<Uint8List?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return null;
  }
  try {
    return await ref.watch(authApiProvider).avatar();
  } catch (_) {
    return null;
  }
});

final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref, int pending) async {
    if (pending > 0) {
      final choice = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Keluar dari AIMS?'),
          content: Text('Ada $pending perubahan yang belum tersinkron.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop('keep'),
              child: const Text('Keluar dan pertahankan data'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop('discard'),
              child: const Text('Keluar dan buang data'),
            ),
          ],
        ),
      );
      if (choice == null) {
        return;
      }
      await ref
          .read(profileControllerProvider.notifier)
          .logout(discardPending: choice == 'discard');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari AIMS?'),
        content: const Text('Anda perlu masuk lagi untuk melanjutkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(profileControllerProvider.notifier)
          .logout(discardPending: false);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    if (session is! SessionAuthenticated) {
      return const Scaffold();
    }
    final profile = session.profile;
    final avatar = ref.watch(avatarProvider).value;
    final sync = ref.watch(syncControllerProvider);
    final unreadNotifications =
        ref.watch(notificationSummaryProvider).value?.unreadCount ?? 0;
    final version = ref.watch(appVersionProvider).value ?? '-';
    final canReplayTutorial = ref.watch(accessibleModulesProvider).isNotEmpty;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AimsColors.navy,
                backgroundImage: avatar != null && avatar.isNotEmpty
                    ? MemoryImage(avatar)
                    : null,
                child: avatar == null || avatar.isEmpty
                    ? Text(
                        profile.fullname.isEmpty
                            ? 'A'
                            : profile.fullname.substring(0, 1),
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.fullname, style: textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Text(profile.username, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final role in profile.roles)
                Chip(
                  label: Text(role, style: const TextStyle(fontSize: 12)),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          Text('Sinkronisasi', style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            '${sync.pending} perubahan tertunda',
            style: textTheme.bodySmall,
          ),
          if (sync.lastStatus == SyncStatus.offline)
            Text(
              'Offline. Data tersimpan di perangkat.',
              style: textTheme.bodySmall?.copyWith(color: AimsColors.pending),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: sync.syncing
                ? null
                : () => ref.read(syncControllerProvider.notifier).syncNow(),
            icon: const Icon(Icons.sync, size: 18),
            label: const Text('Sinkron sekarang'),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          Text('Layanan', style: textTheme.titleMedium),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_none),
            title: const Text('Notifikasi'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (unreadNotifications > 0) ...[
                  NotificationCountBadge(
                    key: const Key('profile-notifications-badge'),
                    count: unreadNotifications,
                    showNotch: true,
                  ),
                  const SizedBox(width: 8),
                ],
                const Icon(Icons.chevron_right, size: 18),
              ],
            ),
            onTap: () => context.push('/notifications'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.fact_check_outlined),
            title: const Text('Pusat Persetujuan'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => context.push('/approvals'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.search),
            title: const Text('Pencarian Global'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => context.push('/search'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.bookmark_border),
            title: const Text('Tersimpan & Favorit'),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => context.push('/workspace'),
          ),
          if (can(profile, 'users:read') ||
              can(profile, 'organization_units:read'))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.admin_panel_settings_outlined),
              title: const Text('Administrasi'),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => context.push('/admin'),
            ),
          if (can(profile, 'findings:cancel') ||
              can(profile, 'corrective_actions:cancel'))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.checklist_outlined),
              title: const Text('Aksi Massal'),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => context.push('/capa/bulk-actions'),
            ),
          if (can(profile, 'audit_logs:read'))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history),
              title: const Text('Audit Trail'),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => context.push('/audit-trail'),
            ),
          if (can(profile, 'reports:read')) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Dashboard Eksekutif'),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => context.push('/reports/executive'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.speed_outlined),
              title: const Text('KPI & Rasio'),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => context.push('/reports/kpi'),
            ),
          ],
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          Text('Tentang', style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('AIMS Mobile $version', style: textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(ApiConfig.baseUrl, style: textTheme.labelSmall),
          const SizedBox(height: 20),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Panduan aplikasi', style: textTheme.titleMedium),
            subtitle: Text(
              'Lihat lagi lima langkah pengenalan.',
              style: textTheme.bodySmall,
            ),
            trailing: const Icon(
              Icons.chevron_right,
              size: 18,
              color: AimsColors.muted,
            ),
            onTap: canReplayTutorial
                ? () {
                    ref.read(tutorialControllerProvider.notifier).replay();
                    context.go('/home');
                  }
                : null,
          ),
          const SizedBox(height: 28),
          OutlinedButton.icon(
            onPressed: () => _logout(context, ref, sync.pending),
            icon: const Icon(
              Icons.logout,
              size: 18,
              color: AimsColors.nonComply,
            ),
            label: const Text(
              'Keluar',
              style: TextStyle(color: AimsColors.nonComply),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AimsColors.nonComply),
            ),
          ),
        ],
      ),
    );
  }
}
