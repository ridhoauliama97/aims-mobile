import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/mobile_page_header.dart';
import '../../core/widgets/scrollable_page.dart';
import '../../core/widgets/sticky_action_bar.dart';
import 'capa_list_controller.dart';

class CapaCreateScreen extends ConsumerStatefulWidget {
  const CapaCreateScreen({super.key, required this.findingId});

  final String findingId;

  @override
  ConsumerState<CapaCreateScreen> createState() => _CapaCreateScreenState();
}

class _CapaCreateScreenState extends ConsumerState<CapaCreateScreen> {
  final _title = TextEditingController();
  final _actionType = TextEditingController(text: 'Corrective');
  final _rootCause = TextEditingController();
  final _rootCauseMethod = TextEditingController();
  late DateTime _plannedStart = _today();
  late DateTime _dueDate = _today().add(const Duration(days: 7));
  String? _createdCapaId;
  String? _error;
  bool _saving = false;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _title.dispose();
    _actionType.dispose();
    _rootCause.dispose();
    _rootCauseMethod.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    final current = start ? _plannedStart : _dueDate;
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null || !mounted) {
      return;
    }
    setState(() {
      if (start) {
        _plannedStart = date;
      } else {
        _dueDate = date;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final title = _title.text.trim();
    final actionType = _actionType.text.trim();
    final createdCapaId = _createdCapaId;
    if (createdCapaId == null) {
      if (title.isEmpty || actionType.isEmpty) {
        setState(() => _error = 'Judul dan jenis tindakan wajib diisi.');
        return;
      }
      if (_dueDate.isBefore(_plannedStart)) {
        setState(() => _error = 'Tanggal selesai harus setelah tanggal mulai.');
        return;
      }
    }
    final repository = ref.read(capaRepositoryProvider);
    if (repository == null) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      var capaId = createdCapaId;
      if (capaId == null) {
        final capa = await repository.createCapa(widget.findingId, {
          'title': title,
          'action_type': actionType,
          'planned_start': _isoDate(_plannedStart),
          'due_date': _isoDate(_dueDate),
        });
        capaId = capa.id;
        _createdCapaId = capaId;
      }
      final cause = _rootCause.text.trim();
      if (cause.isNotEmpty) {
        final method = _rootCauseMethod.text.trim();
        await repository.addRootCause(capaId, {
          'cause_description': cause,
          if (method.isNotEmpty) 'method': method,
          'is_primary': true,
        });
      }
      try {
        await ref
            .read(capaListControllerProvider.notifier)
            .refresh(silent: true);
      } catch (_) {
        // The CAPA exists; the list can refresh on its next load.
      }
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('CAPA dibuat.')),
      );
      Navigator.of(context).pop(true);
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(
          () => _error = _createdCapaId == null
              ? failure.message
              : 'CAPA sudah dibuat, tetapi akar masalah gagal disimpan: ${failure.message} Tekan Simpan untuk mencoba lagi.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _createdCapaId == null
              ? 'Tidak dapat menyimpan CAPA.'
              : 'CAPA sudah dibuat, tetapi akar masalah gagal disimpan. Tekan Simpan untuk mencoba lagi.',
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
    return Scaffold(
      appBar: AppBar(title: const Text('Buat CAPA')),
      body: Column(
        children: [
          Expanded(
            child: ScrollablePage(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const MobilePageHeader(
                    eyebrow: 'CAPA',
                    title: 'Buat CAPA',
                    description:
                        'Tindakan korektif untuk temuan yang dipilih.',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_error != null) ...[
                          Text(
                            _error!,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AimsColors.nonComply),
                          ),
                          const SizedBox(height: 10),
                        ],
                        TextField(
                          key: const Key('capa-title'),
                          controller: _title,
                          enabled: _createdCapaId == null,
                          textInputAction: TextInputAction.next,
                          decoration: _decoration(
                            label: 'Judul',
                            hint: 'Mis. Perbaiki catatan shift',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          key: const Key('capa-action-type'),
                          controller: _actionType,
                          enabled: _createdCapaId == null,
                          textInputAction: TextInputAction.next,
                          decoration: _decoration(
                            label: 'Jenis tindakan',
                            hint: 'Corrective / Preventive',
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _DateField(
                                label: 'Rencana mulai',
                                value: _plannedStart,
                                onTap: _createdCapaId == null
                                    ? () => _pickDate(start: true)
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _DateField(
                                label: 'Jatuh tempo',
                                value: _dueDate,
                                onTap: _createdCapaId == null
                                    ? () => _pickDate(start: false)
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          key: const Key('capa-root-cause'),
                          controller: _rootCause,
                          maxLines: 3,
                          decoration: _decoration(
                            label: 'Akar masalah (opsional)',
                            hint: 'Mis. Standar shift belum diperbarui.',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          key: const Key('capa-root-cause-method'),
                          controller: _rootCauseMethod,
                          decoration: _decoration(
                            label: 'Metode RCA (opsional)',
                            hint: '5 Why / Fishbone / A3',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          StickyActionBar(
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            _createdCapaId == null ? 'Simpan' : 'Coba Lagi',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: _decoration(label: label, hint: '').copyWith(
          suffixIcon: const Icon(
            Icons.event_outlined,
            size: 18,
            color: AimsColors.muted,
          ),
        ),
        child: Text(formatDate(value)),
      ),
    );
  }
}

InputDecoration _decoration({required String label, required String hint}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    isDense: true,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AimsColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AimsColors.border),
    ),
  );
}

String _isoDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
