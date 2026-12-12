import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/theme.dart';
import '../../../core/format/date_format.dart';
import '../../../data/models/report_center.dart';
import '../report_fields.dart';
import '../report_run_controller.dart';

Future<void> showReportRunSheet(
  BuildContext context, {
  required String endpointId,
  required ReportCatalogItem report,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _ReportRunSheet(endpointId: endpointId, report: report),
  );
}

class _ReportRunSheet extends ConsumerStatefulWidget {
  const _ReportRunSheet({required this.endpointId, required this.report});

  final String endpointId;
  final ReportCatalogItem report;

  @override
  ConsumerState<_ReportRunSheet> createState() => _ReportRunSheetState();
}

class _ReportRunSheetState extends ConsumerState<_ReportRunSheet> {
  late final List<ReportField> _fields;
  late final Map<String, String?> _values;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fields = reportFieldsFor(widget.report);
    _values = defaultReportValues(_fields, now: DateTime.now());
  }

  void _run() {
    final error = validateReportValues(_fields, _values);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() => _error = null);
    ref
        .read(reportRunControllerProvider(widget.report.type).notifier)
        .run(widget.endpointId, widget.report.type, reportPayload(_values));
  }

  Future<String?> _pickLookup(
    String title,
    Future<Map<String, String>> future,
  ) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _LookupPicker(title: title, future: future),
    );
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(reportRunControllerProvider(widget.report.type));
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.report.title, style: textTheme.titleLarge),
              const SizedBox(height: 16),
              for (final field in _fields) ...[
                _fieldWidget(field),
                const SizedBox(height: 12),
              ],
              if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(color: AimsColors.nonComply),
                ),
              if (run.error != null)
                Text(
                  run.error!,
                  style: const TextStyle(color: AimsColors.nonComply),
                ),
              if (run.running) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(value: run.progress),
                const SizedBox(height: 4),
                const Text('Membuat laporan…'),
              ],
              if (run.filePath != null && run.error == null) ...[
                const SizedBox(height: 8),
                const Text('PDF berhasil dibuat.'),
                TextButton(
                  onPressed: () => ref
                      .read(reportRunConfigProvider)
                      .openFile(run.filePath!),
                  child: const Text('Buka PDF'),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: run.running ? null : _run,
                child: const Text('Jalankan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldWidget(ReportField field) {
    switch (field.kind) {
      case ReportFieldKind.organizationUnit:
        final units = ref.watch(organizationUnitsProvider);
        final selected = _values[field.name];
        final name = units.value?[selected];
        return InkWell(
          onTap: () async {
            final id = await _pickLookup(
              'Unit organisasi',
              ref.read(organizationUnitsProvider.future),
            );
            if (id != null) {
              setState(() => _values[field.name] = id);
            }
          },
          child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Unit organisasi'),
            child: Text(name ?? 'Pilih unit'),
          ),
        );
      case ReportFieldKind.auditProgram:
        final programs = ref.watch(auditProgramsProvider);
        if (programs.hasError) {
          return const Text('Tidak berhak melihat program audit.');
        }
        final selected = _values[field.name];
        final name = programs.value?[selected];
        return InkWell(
          onTap: () async {
            final id = await _pickLookup(
              'Program audit',
              ref.read(auditProgramsProvider.future),
            );
            if (id != null) {
              setState(() => _values[field.name] = id);
            }
          },
          child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Program audit'),
            child: Text(name ?? 'Pilih program'),
          ),
        );
      case ReportFieldKind.date:
        final value = _values[field.name];
        final label = field.name == 'period_start'
            ? 'Periode mulai'
            : 'Periode akhir';
        return InkWell(
          onTap: () async {
            final initial = DateTime.tryParse(value ?? '') ?? DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: initial,
              firstDate: DateTime(2015),
              lastDate: DateTime(2100),
            );
            if (picked != null) {
              setState(
                () => _values[field.name] = formatReportDate(picked),
              );
            }
          },
          child: InputDecorator(
            decoration: InputDecoration(labelText: label),
            child: Text(
              value == null ? 'Pilih tanggal' : formatDate(DateTime.parse(value)),
            ),
          ),
        );
      case ReportFieldKind.status:
        return DropdownButtonFormField<String>(
          initialValue: _values[field.name] ?? 'completed',
          decoration: const InputDecoration(labelText: 'Status'),
          items: [
            for (final status in reportStatusOptions)
              DropdownMenuItem(value: status, child: Text(status)),
          ],
          onChanged: (value) => setState(() => _values[field.name] = value),
        );
      case ReportFieldKind.text:
        return TextFormField(
          initialValue: _values[field.name],
          decoration: InputDecoration(labelText: field.name),
          onChanged: (value) => _values[field.name] = value,
        );
    }
  }
}

class _LookupPicker extends StatefulWidget {
  const _LookupPicker({required this.title, required this.future});

  final String title;
  final Future<Map<String, String>> future;

  @override
  State<_LookupPicker> createState() => _LookupPickerState();
}

class _LookupPickerState extends State<_LookupPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                widget.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Cari',
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Expanded(
              child: FutureBuilder<Map<String, String>>(
                future: widget.future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Tidak dapat memuat data.'),
                    );
                  }
                  final entries = (snapshot.data ?? const <String, String>{})
                      .entries
                      .where(
                        (entry) => entry.value
                            .toLowerCase()
                            .contains(_query.toLowerCase()),
                      )
                      .toList(growable: false);
                  return ListView.builder(
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return ListTile(
                        title: Text(entry.value),
                        onTap: () => Navigator.of(context).pop(entry.key),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
