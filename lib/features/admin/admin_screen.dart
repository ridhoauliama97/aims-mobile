import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/admin.dart';
import '../../data/models/page_result.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key, this.initialTab});

  final String? initialTab;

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
    final tabs = <({String id, String label, Widget child})>[
      if (canUsers)
        (id: 'users', label: 'Pengguna', child: const _AdminUsersTab()),
      if (canUnits)
        (id: 'units', label: 'Unit Organisasi', child: const _AdminUnitsTab()),
    ];
    final matchIndex = tabs.indexWhere((tab) => tab.id == initialTab);
    final initialIndex = matchIndex < 0 ? 0 : matchIndex;
    final usersValue = canUsers
        ? ref.watch(adminUsersProvider((query: '', status: '')))
        : null;
    final unitsValue = canUnits ? ref.watch(adminOrgUnitsProvider('')) : null;
    final usersPage = usersValue?.value;
    final unitsPage = unitsValue?.value;
    final totalUsers = usersPage?.total;
    final totalUnits = unitsPage?.total;
    final activeUnits = unitsPage?.items.where((unit) => unit.isActive).length;
    final unitTypes = unitsPage?.items
        .map((unit) => unit.unitType)
        .toSet()
        .length;
    return DefaultTabController(
      length: tabs.length,
      initialIndex: initialIndex,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Administrasi'),
          bottom: TabBar(tabs: [for (final tab in tabs) Tab(text: tab.label)]),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: MetricGrid(
                items: [
                  DashboardMetric(
                    label: 'Total pengguna',
                    value: totalUsers == null ? '—' : '$totalUsers',
                  ),
                  DashboardMetric(
                    label: 'Total unit',
                    value: totalUnits == null ? '—' : '$totalUnits',
                  ),
                  DashboardMetric(
                    label: 'Unit aktif',
                    value: activeUnits == null ? '—' : '$activeUnits',
                  ),
                  DashboardMetric(
                    label: 'Tipe unit',
                    value: unitTypes == null ? '—' : '$unitTypes',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: TabBarView(children: [for (final tab in tabs) tab.child]),
            ),
          ],
        ),
      ),
    );
  }
}

String _initials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList(growable: false);
  if (words.isEmpty) {
    return '?';
  }
  if (words.length == 1) {
    return words.first.substring(0, 1).toUpperCase();
  }
  return '${words.first.substring(0, 1)}${words[1].substring(0, 1)}'
      .toUpperCase();
}

class _RolePill extends StatelessWidget {
  const _RolePill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AimsColors.blue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AimsColors.blue.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AimsColors.navy,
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
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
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
                      adminUsersProvider((query: _query, status: _status))
                          .future,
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
                        key: Key('admin-user-${user.id}'),
                        margin: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () async {
                            await context.push<void>('/admin/users/${user.id}');
                            if (mounted) {
                              ref.invalidate(adminUsersProvider);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AimsColors.navy.withValues(
                                    alpha: 0.08,
                                  ),
                                  child: Text(
                                    _initials(user.displayName),
                                    style: const TextStyle(
                                      fontFamily: 'Plus Jakarta Sans',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AimsColors.navy,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              user.displayName,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          StatusBadge(status: user.status),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        user.username,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      if (user.email != null &&
                                          user.email!.trim().isNotEmpty)
                                        Text(
                                          user.email!,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AimsColors.muted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      if (user.roles.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            for (final role in user.roles.take(
                                              2,
                                            ))
                                              _RolePill(role.name),
                                            if (user.roles.length > 2)
                                              _RolePill(
                                                '+${user.roles.length - 2} peran',
                                              ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(
                                    Icons.chevron_right,
                                    size: 18,
                                    color: AimsColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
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

class _UnitNode {
  const _UnitNode(this.unit, this.depth, this.hasChildren);

  final AdminOrgUnit unit;
  final int depth;
  final bool hasChildren;
}

List<_UnitNode> _flattenUnits(List<AdminOrgUnit> units, Set<String> collapsed) {
  final byId = {for (final unit in units) unit.id: unit};
  final childrenByParent = <String?, List<AdminOrgUnit>>{};
  for (final unit in units) {
    final parentId =
        unit.parentUnitId != null && byId.containsKey(unit.parentUnitId)
        ? unit.parentUnitId
        : null;
    childrenByParent.putIfAbsent(parentId, () => []).add(unit);
  }
  final nodes = <_UnitNode>[];
  final visited = <String>{};
  void visit(AdminOrgUnit unit, int depth) {
    if (!visited.add(unit.id)) {
      return;
    }
    final children = childrenByParent[unit.id] ?? const <AdminOrgUnit>[];
    nodes.add(_UnitNode(unit, depth, children.isNotEmpty));
    if (collapsed.contains(unit.id)) {
      return;
    }
    for (final child in children) {
      visit(child, depth + 1);
    }
  }

  for (final root in childrenByParent[null] ?? const <AdminOrgUnit>[]) {
    visit(root, 0);
  }
  return nodes;
}

IconData _unitTypeIcon(String type) {
  return switch (type) {
    'company' => Icons.business_outlined,
    'plant' => Icons.factory_outlined,
    'division' => Icons.call_split_outlined,
    'department' => Icons.meeting_room_outlined,
    'section' => Icons.view_agenda_outlined,
    'area' => Icons.place_outlined,
    _ => Icons.account_tree_outlined,
  };
}

class _AdminUnitsTab extends ConsumerStatefulWidget {
  const _AdminUnitsTab();

  @override
  ConsumerState<_AdminUnitsTab> createState() => _AdminUnitsTabState();
}

class _AdminUnitsTabState extends ConsumerState<_AdminUnitsTab> {
  final _search = TextEditingController();
  String _query = '';
  String _typeFilter = '';
  final _collapsed = <String>{};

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
    final canCreate =
        profile == null || can(profile, 'organization_units:create');
    final value = ref.watch(adminOrgUnitsProvider(_query));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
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
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah'),
                ),
              ],
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final entry in [
                (type: '', label: 'Semua'),
                for (final type in adminUnitTypes)
                  (type: type, label: adminUnitTypeLabel(type)),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
                  child: ChoiceChip(
                    key: Key(
                      'admin-unit-filter-${entry.type.isEmpty ? 'all' : entry.type}',
                    ),
                    label: Text(entry.label),
                    selected: _typeFilter == entry.type,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _typeFilter = entry.type),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: AsyncView<PageResult<AdminOrgUnit>>(
            value: value,
            onRetry: () => ref.invalidate(adminOrgUnitsProvider(_query)),
            builder: (page) {
              final filtered = _typeFilter.isEmpty
                  ? page.items
                  : page.items
                        .where((unit) => unit.unitType == _typeFilter)
                        .toList(growable: false);
              final nodes = _flattenUnits(filtered, _collapsed);
              if (nodes.isEmpty) {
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
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 32),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${nodes.length} unit',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    for (final node in nodes)
                      Padding(
                        padding: EdgeInsets.only(
                          left: node.depth * 16.0,
                          bottom: 8,
                        ),
                        child: Card(
                          key: Key('admin-unit-${node.unit.id}'),
                          margin: EdgeInsets.zero,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () async {
                              await context.push<void>(
                                '/admin/organization-units/${node.unit.id}',
                              );
                              if (mounted) {
                                _invalidateUnits();
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(4, 8, 10, 8),
                              child: Row(
                                children: [
                                  if (node.hasChildren)
                                    IconButton(
                                      key: Key(
                                        'admin-unit-toggle-${node.unit.id}',
                                      ),
                                      tooltip: _collapsed.contains(node.unit.id)
                                          ? 'Tampilkan turunan'
                                          : 'Sembunyikan turunan',
                                      visualDensity: VisualDensity.compact,
                                      constraints: const BoxConstraints(
                                        minWidth: 36,
                                        minHeight: 36,
                                      ),
                                      padding: EdgeInsets.zero,
                                      onPressed: () {
                                        setState(() {
                                          if (!_collapsed.add(node.unit.id)) {
                                            _collapsed.remove(node.unit.id);
                                          }
                                        });
                                      },
                                      icon: Icon(
                                        _collapsed.contains(node.unit.id)
                                            ? Icons.chevron_right
                                            : Icons.expand_more,
                                        size: 20,
                                        color: AimsColors.muted,
                                      ),
                                    )
                                  else
                                    const SizedBox(width: 36),
                                  Icon(
                                    _unitTypeIcon(node.unit.unitType),
                                    size: 20,
                                    color: AimsColors.navy,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          node.unit.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${adminUnitTypeLabel(node.unit.unitType)} · ${node.unit.code}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AimsColors.muted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusBadge(
                                    status: node.unit.isActive
                                        ? 'active'
                                        : 'inactive',
                                  ),
                                  const SizedBox(width: 2),
                                  const Icon(
                                    Icons.chevron_right,
                                    size: 18,
                                    color: AimsColors.muted,
                                  ),
                                ],
                              ),
                            ),
                          ),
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
