import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/theme.dart';
import '../../core/format/date_format.dart';
import '../../core/http/app_failure.dart';
import '../../core/widgets/lookup_sheet.dart';
import '../../core/widgets/mobile_page_header.dart';
import '../../core/widgets/scrollable_page.dart';
import '../../core/widgets/sticky_action_bar.dart';
import '../../data/models/five_s_schedule.dart';
import '../../data/models/lookup_option.dart';

class FiveSScheduleFormScreen extends ConsumerStatefulWidget {
  const FiveSScheduleFormScreen({super.key});

  @override
  ConsumerState<FiveSScheduleFormScreen> createState() =>
      _FiveSScheduleFormScreenState();
}

class _FiveSScheduleFormScreenState
    extends ConsumerState<FiveSScheduleFormScreen> {
  final _titleController = TextEditingController();
  late DateTime _scheduledStart = _defaultStart();
  LookupOption? _area;
  LookupOption? _assessor;
  String? _areaError;
  String? _assessorError;
  bool _saving = false;

  static DateTime _defaultStart() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1, 8);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickArea() async {
    final option = await showLookupSheet(
      context,
      path: '/five-s-areas',
      title: 'Pilih area 5S',
    );
    if (option != null && mounted) {
      setState(() {
        _area = option;
        _areaError = null;
      });
    }
  }

  Future<void> _pickAssessor() async {
    final option = await showLookupSheet(
      context,
      path: '/users',
      title: 'Pilih assessor',
    );
    if (option != null && mounted) {
      setState(() {
        _assessor = option;
        _assessorError = null;
      });
    }
  }

  Future<void> _pickSchedule() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledStart,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledStart),
    );
    if (time == null || !mounted) {
      return;
    }
    setState(() {
      _scheduledStart = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    final area = _area;
    final assessor = _assessor;
    setState(() {
      _areaError = area == null ? 'Area wajib dipilih' : null;
      _assessorError = assessor == null ? 'Assessor wajib dipilih' : null;
    });
    if (area == null || assessor == null) {
      return;
    }
    final repository = ref.read(fiveSRepositoryProvider);
    if (repository == null) {
      return;
    }
    setState(() => _saving = true);
    try {
      await repository.createSchedule(
        FiveSScheduleDraft(
          areaId: area.id,
          title: _titleController.text,
          scheduledStart: _scheduledStart,
          assessorUserId: assessor.id,
        ),
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jadwal 5S dibuat dan dijadwalkan.')),
      );
      Navigator.of(context).pop(true);
    } on AppFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat menyimpan jadwal 5S.')),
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
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal 5S Baru')),
      body: Column(
        children: [
          Expanded(
            child: ScrollablePage(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const MobilePageHeader(
                    eyebrow: '05 / JADWAL 5S',
                    title: 'Jadwal 5S baru',
                    description: 'Pilih area, assessor, dan waktu patroli.',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PickerField(
                          label: 'Area',
                          hint: 'Pilih area',
                          value: _area?.label,
                          error: _areaError,
                          onTap: _pickArea,
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _titleController,
                          textInputAction: TextInputAction.next,
                          decoration: _decoration(
                            label: 'Judul (opsional)',
                            hint: 'Mis. Patroli area produksi',
                          ),
                        ),
                        const SizedBox(height: 14),
                        _PickerField(
                          label: 'Jadwal mulai',
                          hint: 'Pilih tanggal dan waktu',
                          value: formatDateTime(_scheduledStart),
                          onTap: _pickSchedule,
                        ),
                        const SizedBox(height: 14),
                        _PickerField(
                          label: 'Assessor',
                          hint: 'Pilih assessor',
                          value: _assessor?.label,
                          error: _assessorError,
                          onTap: _pickAssessor,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Jadwal langsung masuk ke status terjadwal dan siap dimulai.',
                          style: textTheme.bodySmall,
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

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.hint,
    required this.onTap,
    this.value,
    this.error,
  });

  final String label;
  final String hint;
  final String? value;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null && value!.trim().isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: _decoration(label: label, hint: '').copyWith(
          errorText: error,
          suffixIcon: const Icon(
            Icons.expand_more,
            size: 20,
            color: AimsColors.muted,
          ),
        ),
        isEmpty: !hasValue,
        child: Text(
          hasValue ? value! : hint,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: hasValue ? AimsColors.ink : AimsColors.muted,
          ),
        ),
      ),
    );
  }
}
