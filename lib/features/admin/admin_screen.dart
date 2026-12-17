import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/admin.dart';
import '../../data/models/page_result.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    final canUsers = profile == null || can(profile, 'users:read');
    final canUnits = profile == null || can(profile, 'organization_units:read');
    if (!canUsers && !canUnits) {
      return Scaffold(
        appBar: AppBar(title: const Text('Administrasi')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses administrasi.'),
        ),
      );
    }
    final tabs = <({String label, Widget child})>[
      if (canUsers)
        (label: 'Pengguna', child: const _AdminUsersTab()),
      if (canUnits)
        (label: 'Unit Organisasi', child: const _AdminUnitsTab()),
    ];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Administrasi'),
          bottom: TabBar(
            tabs: [
              for (final tab in tabs) Tab(text: tab.label),
            ],
          ),
        ),
        body: TabBarView(
          children: [for (final tab in tabs) tab.child],
        ),
      ),
    );
  }
}

class _AdminUsersTab extends ConsumerStatefulWidget {
  const _AdminUsersTab();

  @override
  ConsumerState<_AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends ConsumerState<_AdminUsersTab> {
  final _search = TextEditingController();
  String _query = '';
  String _status = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submitSearch() {
    setState(() => _query = _search.text.trim());
  }

  Future<void> _openCreate() async {
    final created = await context.push<bool>('/admin/users/new');
    if (!mounted) {
      return;
    }
    ref.invalidate(adminUsersProvider);
    if (created == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengguna berhasil dibuat.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    final canCreate = profile == null || can(profile, 'users:create');
    final value = ref.watch(
      adminUsersProvider((query: _query, status: _status)),
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            key: const Key('admin-user-search'),
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submitSearch(),
            decoration: InputDecoration(
              hintText: 'Cari nama, username, atau email...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                key: const Key('admin-user-search-submit'),
                tooltip: 'Cari',
                onPressed: _submitSearch,
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      key: const Key('admin-user-status-all'),
                      label: const Text('Semua'),
                      selected: _status.isEmpty,
                      onSelected: (_) => setState(() => _status = ''),
                    ),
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
              ),
              if (canCreate) ...[
                const SizedBox(width: 8),
                FilledButton.icon(
                  key: const Key('admin-user-add'),
                  onPressed: _openCreate,
                  icon: const Icon(Icons.person_add_alt_1, size: 18),
                  label: const Text('Tambah'),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: AsyncView<PageResult<AdminUser>>(
            value: value,
            onRetry: () => ref.invalidate(
              adminUsersProvider((query: _query, status: _status)),
            ),
            builder: (page) {
              if (page.items.isEmpty) {
                return const Center(
                  child: Text(
                    'Tidak ada pengguna yang cocok.',
                    style: TextStyle(color: AimsColors.muted),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(
                    adminUsersProvider((query: _query, status: _status)),
                  );
                  try {
                    await ref.read(
                      adminUsersProvider((query: _query, status: _status)).future,
                    );
                  } catch (_) {
                    // Rendered by AsyncView.
                  }
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${page.total} pengguna',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    for (final user in page.items)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          key: Key('admin-user-${user.id}'),
                          leading: const Icon(
                            Icons.person_outline,
                            color: AimsColors.navy,
                          ),
                          title: Text(user.displayName),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.username),
                              if (user.roles.isNotEmpty)
                                Text(
                                  user.roles.map((role) => role.name).join(', '),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AimsColors.muted,
                                  ),
                                ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StatusBadge(status: user.status),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right, size: 18),
                            ],
                          ),
                          onTap: () async {
                            await context.push<void>(
                              '/admin/users/${user.id}',
                            );
                            if (mounted) {
                              ref.invalidate(adminUsersProvider);
                            }
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AdminUnitsTab extends ConsumerStatefulWidget {
  const _AdminUnitsTab();

  @override
  ConsumerState<_AdminUnitsTab> createState() => _AdminUnitsTabState();
}

class _AdminUnitsTabState extends ConsumerState<_AdminUnitsTab> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submitSearch() {
    setState(() => _query = _search.text.trim());
  }

  Future<void> _openCreate() async {
    final created = await context.push<bool>('/admin/organization-units/new');
    if (!mounted) {
      return;
    }
    _invalidateUnits();
    if (created == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unit organisasi berhasil dibuat.')),
      );
    }
  }

  void _invalidateUnits() {
    ref.invalidate(adminOrgUnitsProvider);
    ref.invalidate(adminAllOrgUnitsProvider);
    ref.invalidate(organizationUnitsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    final canCreate = profile == null || can(profile, 'organization_units:create');
    final value = ref.watch(adminOrgUnitsProvider(_query));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('admin-unit-search'),
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _submitSearch(),
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau kode unit...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      key: const Key('admin-unit-search-submit'),
                      tooltip: 'Cari',
                      onPressed: _submitSearch,
                      icon: const Icon(Icons.arrow_forward),
                    ),
                  ),
                ),
              ),
              if (canCreate) ...[
                const SizedBox(width: 8),
                FilledButton.icon(
                  key: const Key('admin-unit-add'),
                  onPressed: _openCreate,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah'),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: AsyncView<PageResult<AdminOrgUnit>>(
            value: value,
            onRetry: () => ref.invalidate(adminOrgUnitsProvider(_query)),
            builder: (page) {
              if (page.items.isEmpty) {
                return const Center(
                  child: Text(
                    'Tidak ada unit organisasi yang cocok.',
                    style: TextStyle(color: AimsColors.muted),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(adminOrgUnitsProvider(_query));
                  try {
                    await ref.read(adminOrgUnitsProvider(_query).future);
                  } catch (_) {
                    // Rendered by AsyncView.
                  }
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${page.total} unit',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    for (final unit in page.items)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          key: Key('admin-unit-${unit.id}'),
                          leading: const Icon(
                            Icons.account_tree_outlined,
                            color: AimsColors.navy,
                          ),
                          title: Text(unit.name),
                          subtitle: Text(
                            '${adminUnitTypeLabel(unit.unitType)} · ${unit.code}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StatusBadge(
                                status: unit.isActive ? 'active' : 'inactive',
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right, size: 18),
                            ],
                          ),
                          onTap: () async {
                            await context.push<void>(
                              '/admin/organization-units/${unit.id}',
                            );
                            if (mounted) {
                              _invalidateUnits();
                            }
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
