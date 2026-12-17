import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../core/format/date_format.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/admin.dart';
import '../auth/permissions.dart';
import '../session/session_controller.dart';

class AdminOrgUnitDetailScreen extends ConsumerWidget {
  const AdminOrgUnitDetailScreen({super.key, required this.unitId});

  final String unitId;

  Future<void> _openEdit(BuildContext context, WidgetRef ref) async {
    final changed = await context.push<bool>(
      '/admin/organization-units/$unitId/edit',
    );
    if (changed != true || !context.mounted) {
      return;
    }
    ref.invalidate(adminOrgUnitDetailProvider(unitId));
    ref.invalidate(adminOrgUnitsProvider);
    ref.invalidate(adminAllOrgUnitsProvider);
    ref.invalidate(organizationUnitsProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unit organisasi berhasil diperbarui.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    if (profile != null && !can(profile, 'organization_units:read')) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Unit Organisasi')),
        body: const Center(
          child: Text('Akun Anda belum memiliki akses administrasi unit.'),
        ),
      );
    }
    final canUpdate = profile == null || can(profile, 'organization_units:update');
    final unitNames = ref.watch(organizationUnitsProvider).value;
    final value = ref.watch(adminOrgUnitDetailProvider(unitId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Unit Organisasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(adminOrgUnitDetailProvider(unitId)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncView<AdminOrgUnit>(
        value: value,
        onRetry: () => ref.invalidate(adminOrgUnitDetailProvider(unitId)),
        builder: (unit) {
          final parentLabel = unit.parentUnitId == null
              ? '—'
              : (unitNames?[unit.parentUnitId] ?? unit.parentUnitId!);
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminOrgUnitDetailProvider(unitId));
              try {
                await ref.read(adminOrgUnitDetailProvider(unitId).future);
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
                            unit.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${adminUnitTypeLabel(unit.unitType)} · ${unit.code}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      status: unit.isActive ? 'active' : 'inactive',
                    ),
                  ],
                ),
                if (canUpdate) ...[
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    key: const Key('admin-unit-edit'),
                    onPressed: () => _openEdit(context, ref),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Ubah unit'),
                  ),
                ],
                const SizedBox(height: 14),
                DashboardSection(
                  title: 'Unit Organisasi',
                  child: DashboardKeyValueList(
                    rows: [
                      (label: 'Kode', value: unit.code),
                      (
                        label: 'Tipe',
                        value: adminUnitTypeLabel(unit.unitType),
                      ),
                      (label: 'Induk', value: parentLabel),
                      (label: 'Kedalaman', value: '${unit.depth}'),
                    ],
                  ),
                ),
                DashboardSection(
                  title: 'Metadata',
                  child: DashboardKeyValueList(
                    rows: [
                      (
                        label: 'Dibuat',
                        value: unit.createdAt == null
                            ? '—'
                            : formatDateTime(unit.createdAt!),
                      ),
                      (
                        label: 'Diubah',
                        value: unit.updatedAt == null
                            ? '—'
                            : formatDateTime(unit.updatedAt!),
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
