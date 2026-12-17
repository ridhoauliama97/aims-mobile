import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/scrollable_page.dart';
import '../../core/widgets/sticky_action_bar.dart';
import '../../data/models/admin.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

class AdminUserFormScreen extends ConsumerWidget {
  const AdminUserFormScreen({super.key, this.userId});

  final String? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    final isEdit = userId != null;
    final permission = isEdit ? 'users:update' : 'users:create';
    if (profile != null && !can(profile, permission)) {
      return Scaffold(
        appBar: AppBar(
          title: Text(isEdit ? 'Ubah Pengguna' : 'Tambah Pengguna'),
        ),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses untuk mengubah pengguna.'),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Ubah Pengguna' : 'Tambah Pengguna'),
      ),
      body: isEdit
          ? AsyncView<AdminUser>(
              value: ref.watch(adminUserDetailProvider(userId!)),
              onRetry: () =>
                  ref.invalidate(adminUserDetailProvider(userId!)),
              builder: (user) => _UserForm(initial: user),
            )
          : const _UserForm(),
    );
  }
}

class _UserForm extends ConsumerStatefulWidget {
  const _UserForm({this.initial});

  final AdminUser? initial;

  @override
  ConsumerState<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends ConsumerState<_UserForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _username;
  late final TextEditingController _displayName;
  late final TextEditingController _email;
  late final TextEditingController _password;
  late String _status;
  bool _saving = false;
  bool _obscure = true;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _username = TextEditingController(text: initial?.username ?? '');
    _displayName = TextEditingController(text: initial?.displayName ?? '');
    _email = TextEditingController(text: initial?.email ?? '');
    _password = TextEditingController();
    _status = initial?.status ?? 'active';
  }

  @override
  void dispose() {
    _username.dispose();
    _displayName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _saving = true);
    try {
      final repository = ref.read(adminRepositoryProvider);
      final email = _email.text.trim();
      final initial = widget.initial;
      if (initial == null) {
        await repository.createUser(
          username: _username.text.trim(),
          displayName: _displayName.text.trim(),
          email: email.isEmpty ? null : email,
          password: _password.text,
          status: _status,
        );
      } else {
        await repository.updateUser(
          id: initial.id,
          displayName: _displayName.text.trim(),
          email: email.isEmpty ? null : email,
          status: _status,
        );
      }
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on AppFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text(failure.message),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AimsColors.nonComply,
            content: Text('Gagal menyimpan pengguna.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScrollablePage(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      stickyFooter: StickyActionBar(
        child: FilledButton(
          key: const Key('admin-user-save'),
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('admin-user-username'),
              controller: _isEdit ? null : _username,
              initialValue: _isEdit ? widget.initial!.username : null,
              enabled: !_isEdit,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Username'),
              validator: (value) {
                if (_isEdit) {
                  return null;
                }
                if (value == null || value.trim().isEmpty) {
                  return 'Username wajib diisi.';
                }
                if (value.trim().length > 100) {
                  return 'Username maksimal 100 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('admin-user-display-name'),
              controller: _displayName,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Nama tampilan'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama tampilan wajib diisi.';
                }
                if (value.trim().length > 200) {
                  return 'Nama tampilan maksimal 200 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('admin-user-email'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Email (opsional)',
              ),
              validator: (value) {
                if (value != null && value.trim().length > 200) {
                  return 'Email maksimal 200 karakter.';
                }
                return null;
              },
            ),
            if (!_isEdit) ...[
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('admin-user-password'),
                controller: _password,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Kata sandi',
                  suffixIcon: IconButton(
                    tooltip: _obscure
                        ? 'Tampilkan kata sandi'
                        : 'Sembunyikan kata sandi',
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.length < 8) {
                    return 'Kata sandi minimal 8 karakter.';
                  }
                  if (value.length > 128) {
                    return 'Kata sandi maksimal 128 karakter.';
                  }
                  return null;
                },
              ),
            ],
            const SizedBox(height: 16),
            Text('Status', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  key: const Key('admin-user-status-active'),
                  label: const Text('Aktif'),
                  selected: _status == 'active',
                  onSelected: (_) => setState(() => _status = 'active'),
                ),
                ChoiceChip(
                  key: const Key('admin-user-status-inactive'),
                  label: const Text('Nonaktif'),
                  selected: _status == 'inactive',
                  onSelected: (_) => setState(() => _status = 'inactive'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
