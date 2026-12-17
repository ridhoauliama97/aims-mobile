import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/lookup_sheet.dart';
import '../../core/widgets/mobile_page_header.dart';
import '../../core/widgets/scrollable_page.dart';
import '../../core/widgets/sticky_action_bar.dart';
import '../../data/models/finding_detail.dart';
import '../../data/models/lookup_option.dart';
import 'finding_detail_screen.dart';

class FindingEditScreen extends ConsumerWidget {
  const FindingEditScreen({super.key, required this.findingId});

  final String findingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(findingDetailProvider(findingId));
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Temuan')),
      body: AsyncView<FindingDetail>(
        value: value,
        onRetry: () => ref.invalidate(findingDetailProvider(findingId)),
        builder: (detail) => _FindingEditForm(detail: detail),
      ),
    );
  }
}

class _FindingEditForm extends ConsumerStatefulWidget {
  const _FindingEditForm({required this.detail});

  final FindingDetail detail;

  @override
  ConsumerState<_FindingEditForm> createState() => _FindingEditFormState();
}

class _FindingEditFormState extends ConsumerState<_FindingEditForm> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _condition;
  late final TextEditingController _criteria;
  late final TextEditingController _cause;
  late final TextEditingController _impact;
  late final TextEditingController _recommendation;
  DateTime? _dueDate;
  String? _findingTypeId;
  String? _classificationId;
  LookupOption? _findingType;
  LookupOption? _classification;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final detail = widget.detail;
    _title = TextEditingController(text: detail.summary.title);
    _description = TextEditingController(text: detail.description ?? '');
    _condition = TextEditingController(text: detail.conditionFound ?? '');
    _criteria = TextEditingController(text: detail.criteria ?? '');
    _cause = TextEditingController(text: detail.causeSummary ?? '');
    _impact = TextEditingController(text: detail.impact ?? '');
    _recommendation = TextEditingController(text: detail.recommendation ?? '');
    _dueDate = detail.summary.dueDate;
    _findingTypeId = detail.summary.findingTypeId;
    _classificationId = detail.summary.findingClassificationId;
  }

  Future<void> _pickFindingType() async {
    final option = await showLookupSheet(
      context,
      path: '/finding-types',
      title: 'Pilih jenis temuan',
    );
    if (option != null && mounted) {
      setState(() {
        _findingType = option;
        _findingTypeId = option.id;
      });
    }
  }

  Future<void> _pickClassification() async {
    final option = await showLookupSheet(
      context,
      path: '/finding-classifications',
      title: 'Pilih klasifikasi temuan',
    );
    if (option != null && mounted) {
      setState(() {
        _classification = option;
        _classificationId = option.id;
      });
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _condition.dispose();
    _criteria.dispose();
    _cause.dispose();
    _impact.dispose();
    _recommendation.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now.add(const Duration(days: 14)),
      firstDate: DateTime(now.year - 1),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final title = _title.text.trim();
    final description = _description.text.trim();
    if (title.isEmpty || description.isEmpty) {
      setState(() => _error = 'Judul dan deskripsi wajib diisi.');
      return;
    }
    final repository = ref.read(findingRepositoryProvider);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await repository.update(widget.detail.id, {
        'title': title,
        'finding_type_id': _findingTypeId,
        'finding_classification_id': _classificationId,
        'description': description,
        'condition_found': _nullable(_condition.text),
        'criteria': _nullable(_criteria.text),
        'cause_summary': _nullable(_cause.text),
        'impact': _nullable(_impact.text),
        'recommendation': _nullable(_recommendation.text),
        'due_date': _dueDate == null ? null : _isoDate(_dueDate!),
      });
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Temuan diperbarui.')));
      Navigator.of(context).pop(true);
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() => _error = failure.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak dapat memperbarui temuan.');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final types =
        ref.watch(findingTypesProvider).value ?? const <LookupOption>[];
    final classifications =
        ref.watch(findingClassificationsProvider).value ??
        const <LookupOption>[];
    final typeLabel =
        _findingType?.label ?? lookupLabelFor(types, _findingTypeId);
    final classificationLabel =
        _classification?.label ??
        lookupLabelFor(classifications, _classificationId);
    return Column(
      children: [
        Expanded(
          child: ScrollablePage(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MobilePageHeader(
                  eyebrow: widget.detail.summary.findingNo ?? 'TEMUAN',
                  title: 'Ubah temuan',
                  description: 'Perubahan disimpan langsung ke server dan tetap mengikuti aturan status temuan.',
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
                        key: const Key('finding-edit-title'),
                        controller: _title,
                        textInputAction: TextInputAction.next,
                        decoration: _decoration(
                          label: 'Judul',
                          hint: 'Mis. Log shift belum lengkap',
                        ),
                      ),
                      const SizedBox(height: 14),
                      _LookupField(
                        key: const Key('finding-edit-type'),
                        label: 'Jenis temuan',
                        value: typeLabel,
                        onTap: _pickFindingType,
                      ),
                      const SizedBox(height: 14),
                      _LookupField(
                        key: const Key('finding-edit-classification'),
                        label: 'Klasifikasi',
                        value: classificationLabel,
                        onTap: _pickClassification,
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        key: const Key('finding-edit-description'),
                        controller: _description,
                        maxLines: 3,
                        decoration: _decoration(
                          label: 'Deskripsi',
                          hint: 'Uraian temuan',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _condition,
                        maxLines: 2,
                        decoration: _decoration(
                          label: 'Kondisi ditemukan',
                          hint: 'Opsional',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _criteria,
                        maxLines: 2,
                        decoration: _decoration(
                          label: 'Kriteria',
                          hint: 'Opsional',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _cause,
                        maxLines: 2,
                        decoration: _decoration(
                          label: 'Penyebab',
                          hint: 'Opsional',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _impact,
                        maxLines: 2,
                        decoration: _decoration(
                          label: 'Dampak',
                          hint: 'Opsional',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _recommendation,
                        maxLines: 2,
                        decoration: _decoration(
                          label: 'Rekomendasi',
                          hint: 'Opsional',
                        ),
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _pickDueDate,
                        borderRadius: BorderRadius.circular(10),
                        child: InputDecorator(
                          decoration:
                              _decoration(
                                label: 'Jatuh tempo',
                                hint: '',
                              ).copyWith(
                                suffixIcon: _dueDate == null
                                    ? const Icon(
                                        Icons.event_outlined,
                                        size: 18,
                                        color: AimsColors.muted,
                                      )
                                    : IconButton(
                                        tooltip: 'Kosongkan jatuh tempo',
                                        onPressed: () =>
                                            setState(() => _dueDate = null),
                                        icon: const Icon(Icons.close, size: 18),
                                      ),
                              ),
                          child: Text(
                            _dueDate == null
                                ? 'Belum ditetapkan'
                                : formatDate(_dueDate!),
                          ),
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
                      : const Text('Simpan'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LookupField extends StatelessWidget {
  const _LookupField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: _decoration(label: label, hint: '').copyWith(
          suffixIcon: const Icon(
            Icons.expand_more,
            size: 18,
            color: AimsColors.muted,
          ),
        ),
        child: Text(value ?? 'Belum ditetapkan'),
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

String? _nullable(String value) {
  final text = value.trim();
  return text.isEmpty ? null : text;
}

String _isoDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
