import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/admin.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

class AdminUserDetailScreen extends ConsumerWidget {
  const AdminUserDetailScreen({super.key, required this.userId});

  final String userId;

  Future<void> _resetPassword(BuildContext context, WidgetRef ref) async {
    final newPassword = await showDialog<String>(
      context: context,
      builder: (context) => const _ResetPasswordDialog(),
    );
    if (newPassword == null || !context.mounted) {
      return;
    }
    try {
      await ref
          .read(adminRepositoryProvider)
          .resetUserPassword(id: userId, newPassword: newPassword);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kata sandi pengguna berhasil diatur ulang.'),
          ),
        );
      }
    } on AppFailure catch (failure) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text(failure.message),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text('Gagal mengatur ulang kata sandi.'),
          ),
        );
      }
    }
  }

  Future<void> _openEdit(BuildContext context, WidgetRef ref) async {
    final changed = await context.push<bool>('/admin/users/$userId/edit');
    if (changed != true || !context.mounted) {
      return;
    }
    ref.invalidate(adminUserDetailProvider(userId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pengguna berhasil diperbarui.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    if (profile != null && !can(profile, 'users:read')) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Pengguna')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses administrasi pengguna.'),
        ),
      );
    }
    final canUpdate = profile == null || can(profile, 'users:update');
    final value = ref.watch(adminUserDetailProvider(userId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pengguna'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(adminUserDetailProvider(userId)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<AdminUser>(
        value: value,
        onRetry: () => ref.invalidate(adminUserDetailProvider(userId)),
        builder: (user) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminUserDetailProvider(userId));
              try {
                await ref.read(adminUserDetailProvider(userId).future);
              } catch (_) {
                // Rendered by AsyncView.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user.username,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: user.status),
                  ],
                ),
                if (canUpdate) ...[
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    key: const Key('admin-user-edit'),
                    onPressed: () => _openEdit(context, ref),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Ubah pengguna'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('admin-user-reset-password'),
                    onPressed: () => _resetPassword(context, ref),
                    icon: const Icon(Icons.key_outlined, size: 18),
                    label: const Text('Atur ulang kata sandi'),
                  ),
                ],
                const SizedBox(height: 14),
                DashboardSection(
                  title: 'Profil',
                  child: DashboardKeyValueList(
                    rows: [
                      (
                        label: 'Email',
                        value: user.email == null || user.email!.isEmpty
                            ? '—'
                            : user.email!,
                      ),
                      (
                        label: 'Provider autentikasi',
                        value: user.authProvider ?? '—',
                      ),
                      (
                        label: 'Login terakhir',
                        value: user.lastLoginAt == null
                            ? 'Belum pernah'
                            : formatDateTime(user.lastLoginAt!),
                      ),
                    ],
                  ),
                ),
                DashboardSection(
                  title: 'Peran',
                  child: user.roles.isEmpty
                      ? const Text(
                          'Belum ada peran.',
                          style: TextStyle(color: AimsColors.muted),
                        )
                      : Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final role in user.roles)
                              Chip(
                                label: Text(
                                  role.name,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                ),
                if (user.employee != null)
                  DashboardSection(
                    title: 'Karyawan',
                    child: DashboardKeyValueList(
                      rows: [
                        (label: 'Nama', value: user.employee!.fullName),
                        (label: 'Kode', value: user.employee!.code),
                        (
                          label: 'Jabatan',
                          value: user.employee!.positionTitle ?? '—',
                        ),
                      ],
                    ),
                  ),
                DashboardSection(
                  title: 'Metadata',
                  child: DashboardKeyValueList(
                    rows: [
                      (
                        label: 'Dibuat',
                        value: user.createdAt == null
                            ? '—'
                            : formatDateTime(user.createdAt!),
                      ),
                      (
                        label: 'Diubah',
                        value: user.updatedAt == null
                            ? '—'
                            : formatDateTime(user.updatedAt!),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog();

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    final password = _password.text;
    final confirm = _confirm.text;
    if (password.length < 8) {
      setState(() => _error = 'Kata sandi minimal 8 karakter.');
      return;
    }
    if (password.length > 128) {
      setState(() => _error = 'Kata sandi maksimal 128 karakter.');
      return;
    }
    if (password != confirm) {
      setState(() => _error = 'Konfirmasi kata sandi tidak sama.');
      return;
    }
    Navigator.of(context).pop(password);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Atur ulang kata sandi'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Semua sesi pengguna ini akan dicabut setelah kata sandi diubah.',
              style: TextStyle(fontSize: 12, color: AimsColors.muted),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('admin-reset-password'),
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Kata sandi baru'),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('admin-reset-password-confirm'),
              controller: _confirm,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Konfirmasi kata sandi baru',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  color: AimsColors.nonComply,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('admin-reset-password-save'),
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
