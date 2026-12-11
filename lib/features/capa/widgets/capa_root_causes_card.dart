import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../data/models/capa_detail.dart';

typedef CapaRootCauseAdd =
    Future<bool> Function(
      String description, {
      String? method,
      bool isPrimary,
    });

class CapaRootCausesCard extends StatelessWidget {
  const CapaRootCausesCard({
    super.key,
    required this.rootCauses,
    required this.enabled,
    required this.onAdd,
    required this.onDelete,
    this.disabledMessage,
  });

  final List<CapaRootCause> rootCauses;
  final bool enabled;
  final CapaRootCauseAdd onAdd;
  final Future<bool> Function(String rootCauseId) onDelete;
  final String? disabledMessage;

  Future<void> _add(BuildContext context) async {
    final result = await showDialog<({String description, String? method, bool isPrimary})>(
      context: context,
      builder: (context) => const _AddRootCauseDialog(),
    );
    if (result == null) {
      return;
    }
    await onAdd(
      result.description,
      method: result.method,
      isPrimary: result.isPrimary,
    );
  }

  Future<void> _delete(BuildContext context, CapaRootCause cause) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus akar masalah?'),
        content: Text(cause.causeDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await onDelete(cause.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Analisis akar masalah',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: enabled ? () => _add(context) : null,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah'),
            ),
          ],
        ),
        if (disabledMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              disabledMessage!,
              style: const TextStyle(fontSize: 12, color: AimsColors.pending),
            ),
          ),
        if (rootCauses.isEmpty)
          Text(
            'Belum ada akar masalah.',
            style: Theme.of(context).textTheme.bodySmall,
          )
        else
          for (final cause in rootCauses) ...[
            const Divider(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cause.causeDescription,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (cause.method != null)
                        Text(
                          cause.method!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      if (cause.isPrimary)
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Text(
                            'Penyebab utama',
                            style: TextStyle(
                              fontSize: 12,
                              color: AimsColors.blue,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (enabled)
                  IconButton(
                    tooltip: 'Hapus akar masalah',
                    onPressed: () => _delete(context, cause),
                    icon: const Icon(Icons.delete_outline, size: 20),
                  ),
              ],
            ),
          ],
      ],
    );
  }
}

class _AddRootCauseDialog extends StatefulWidget {
  const _AddRootCauseDialog();

  @override
  State<_AddRootCauseDialog> createState() => _AddRootCauseDialogState();
}

class _AddRootCauseDialogState extends State<_AddRootCauseDialog> {
  final _description = TextEditingController();
  final _method = TextEditingController();
  bool _primary = false;
  String? _error;

  @override
  void dispose() {
    _description.dispose();
    _method.dispose();
    super.dispose();
  }

  void _save() {
    final description = _description.text.trim();
    if (description.isEmpty) {
      setState(() => _error = 'Akar masalah wajib diisi.');
      return;
    }
    Navigator.of(context).pop((
      description: description,
      method: _method.text.trim().isEmpty ? null : _method.text.trim(),
      isPrimary: _primary,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah akar masalah'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _description,
              autofocus: true,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Akar masalah',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _method,
              decoration: const InputDecoration(
                labelText: 'Metode (5 Why, Fishbone, ...)',
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _primary,
              onChanged: (value) => setState(() => _primary = value ?? false),
              title: const Text('Penyebab utama'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
