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

class AdminOrgUnitFormScreen extends ConsumerWidget {
  const AdminOrgUnitFormScreen({super.key, this.unitId});

  final String? unitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    final isEdit = unitId != null;
    final permission = isEdit
        ? 'organization_units:update'
        : 'organization_units:create';
    if (profile != null && !can(profile, permission)) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            isEdit ? 'Ubah Unit Organisasi' : 'Tambah Unit Organisasi',
          ),
        ),
        body: const Center(
          child: Text(
            'Akun Anda belum memiliki akses untuk mengubah unit organisasi.',
          ),
        ),
      );
    }
    final unitsValue = ref.watch(adminAllOrgUnitsProvider);
    if (isEdit) {
      final detailValue = ref.watch(adminOrgUnitDetailProvider(unitId!));
      return Scaffold(
        appBar: AppBar(title: const Text('Ubah Unit Organisasi')),
        body: AsyncView<AdminOrgUnit>(
          value: detailValue,
          onRetry: () => ref.invalidate(adminOrgUnitDetailProvider(unitId!)),
          builder: (unit) => AsyncView<List<AdminOrgUnit>>(
            value: unitsValue,
            onRetry: () => ref.invalidate(adminAllOrgUnitsProvider),
            builder: (units) => _OrgUnitForm(initial: unit, units: units),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Unit Organisasi')),
      body: AsyncView<List<AdminOrgUnit>>(
        value: unitsValue,
        onRetry: () => ref.invalidate(adminAllOrgUnitsProvider),
        builder: (units) => _OrgUnitForm(units: units),
      ),
    );
  }
}

class _OrgUnitForm extends ConsumerStatefulWidget {
  const _OrgUnitForm({required this.units, this.initial});

  final List<AdminOrgUnit> units;
  final AdminOrgUnit? initial;

  @override
  ConsumerState<_OrgUnitForm> createState() => _OrgUnitFormState();
}

class _OrgUnitFormState extends ConsumerState<_OrgUnitForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _code;
  late final TextEditingController _name;
  late String _unitType;
  String? _parentId;
  late bool _active;
  bool _saving = false;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _code = TextEditingController(text: initial?.code ?? '');
    _name = TextEditingController(text: initial?.name ?? '');
    _unitType = initial?.unitType ?? 'company';
    _parentId = initial?.parentUnitId;
    _active = initial?.isActive ?? true;
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  List<AdminOrgUnit> get _parentOptions {
    final allowed = adminAllowedParentTypes[_unitType] ?? const <String>[];
    return widget.units
        .where((unit) => allowed.contains(unit.unitType))
        .toList(growable: false);
  }

  String _parentName(String? id) {
    if (id == null) {
      return '—';
    }
    for (final unit in widget.units) {
      if (unit.id == id) {
        return unit.name;
      }
    }
    return id;
  }

  void _selectType(String type) {
    setState(() {
      _unitType = type;
      final allowed = adminAllowedParentTypes[type] ?? const <String>[];
      final current = _parentId;
      if (current == null ||
          !widget.units.any(
            (unit) => unit.id == current && allowed.contains(unit.unitType),
          )) {
        _parentId = null;
      }
    });
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _saving = true);
    try {
      final repository = ref.read(adminRepositoryProvider);
      final initial = widget.initial;
      if (initial == null) {
        await repository.createOrgUnit(
          unitType: _unitType,
          parentUnitId: _unitType == 'company' ? null : _parentId,
          code: _code.text.trim(),
          name: _name.text.trim(),
          isActive: _active,
        );
      } else {
        await repository.updateOrgUnit(
          id: initial.id,
          name: _name.text.trim(),
          isActive: _active,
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
            content: Text('Gagal menyimpan unit organisasi.'),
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
    final parentOptions = _parentOptions;
    final textTheme = Theme.of(context).textTheme;
    return ScrollablePage(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      stickyFooter: StickyActionBar(
        child: FilledButton(
          key: const Key('admin-unit-save'),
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
            Text('Tipe unit', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            if (_isEdit)
              Text(
                adminUnitTypeLabel(widget.initial!.unitType),
                style: textTheme.bodyLarge,
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in adminUnitTypes)
                    ChoiceChip(
                      key: Key('admin-unit-type-$type'),
                      label: Text(adminUnitTypeLabel(type)),
                      selected: _unitType == type,
                      onSelected: (_) => _selectType(type),
                    ),
                ],
              ),
            const SizedBox(height: 14),
            if (_isEdit) ...[
              _InfoField(
                label: 'Induk',
                value: _parentName(widget.initial!.parentUnitId),
              ),
              const SizedBox(height: 12),
              _InfoField(label: 'Kode', value: widget.initial!.code),
              const SizedBox(height: 12),
            ] else if (_unitType == 'company') ...[
              const Text(
                'Unit perusahaan tidak memiliki induk.',
                style: TextStyle(fontSize: 13, color: AimsColors.muted),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('admin-unit-code'),
                controller: _code,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Kode'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Kode wajib diisi.';
                  }
                  if (value.trim().length > 50) {
                    return 'Kode maksimal 50 karakter.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
            ] else ...[
              DropdownButtonFormField<String>(
                key: const Key('admin-unit-parent'),
                initialValue: _parentId ?? '',
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Unit induk'),
                items: [
                  DropdownMenuItem(
                    value: '',
                    child: Text(
                      parentOptions.isEmpty
                          ? 'Tidak ada unit induk yang tersedia'
                          : 'Pilih unit induk',
                    ),
                  ),
                  for (final unit in parentOptions)
                    DropdownMenuItem(
                      value: unit.id,
                      child: Text('${unit.name} — ${unit.code}'),
                    ),
                ],
                onChanged: (value) {
                  setState(() {
                    _parentId = value == null || value.isEmpty ? null : value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Unit induk wajib dipilih.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('admin-unit-code'),
                controller: _code,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Kode'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Kode wajib diisi.';
                  }
                  if (value.trim().length > 50) {
                    return 'Kode maksimal 50 karakter.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              key: const Key('admin-unit-name'),
              controller: _name,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Nama unit'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama unit wajib diisi.';
                }
                if (value.trim().length > 200) {
                  return 'Nama unit maksimal 200 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              key: const Key('admin-unit-active'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Unit aktif'),
              value: _active,
              onChanged: (value) => setState(() => _active = value),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoField extends StatelessWidget {
  const _InfoField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: Text(value),
    );
  }
}
