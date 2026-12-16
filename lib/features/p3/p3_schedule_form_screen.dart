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
import '../../data/models/lookup_option.dart';
import '../../data/models/p3_schedule.dart';
import '../../data/models/schedule_create_failure.dart';
import '../../data/models/template_readiness.dart';

class P3ScheduleFormScreen extends ConsumerStatefulWidget {
  const P3ScheduleFormScreen({super.key});

  @override
  ConsumerState<P3ScheduleFormScreen> createState() =>
      _P3ScheduleFormScreenState();
}

class _P3ScheduleFormScreenState extends ConsumerState<P3ScheduleFormScreen> {
  final _titleController = TextEditingController();
  late DateTime _scheduledStart = _defaultStart();
  LookupOption? _lswOption;
  LeaderStandardWorkRef? _lsw;
  LookupOption? _template;
  LookupOption? _assessor;
  String? _lswFieldError;
  String? _lswContextError;
  String? _templateError;
  String? _assessorError;
  String? _retryError;
  String? _createdId;
  bool _loadingLsw = false;
  bool _checkingTemplate = false;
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

  Future<void> _pickLsw() async {
    final option = await showLookupSheet(
      context,
      path: '/leader-standard-work',
      title: 'Pilih Leader Standard Work',
    );
    if (option == null || !mounted) {
      return;
    }
    final repository = ref.read(p3RepositoryProvider);
    if (repository == null) {
      return;
    }
    setState(() {
      _lswOption = option;
      _lsw = null;
      _lswFieldError = null;
      _lswContextError = null;
      _loadingLsw = true;
    });
    try {
      final lsw = await repository.leaderStandardWork(option.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _lsw = lsw;
        _lswContextError = _missingContext(lsw);
        _loadingLsw = false;
      });
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() {
          _lswFieldError = failure.message;
          _loadingLsw = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _lswFieldError = 'Tidak dapat memuat konteks Leader Standard Work.';
          _loadingLsw = false;
        });
      }
    }
  }

  Future<void> _pickTemplate() async {
    if (_createdId != null) {
      return;
    }
    final option = await showLookupSheet(
      context,
      path: '/p3-templates',
      title: 'Pilih template P3',
    );
    if (option == null || !mounted) {
      return;
    }
    setState(() {
      _template = option;
      _templateError = null;
      _checkingTemplate = true;
    });
    try {
      final detail = await ref
          .read(lookupRepositoryProvider)
          .raw('/p3-templates', option.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _templateError = templateReadinessIssue(detail);
        _checkingTemplate = false;
      });
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() {
          _templateError = failure.message;
          _checkingTemplate = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _templateError = 'Tidak dapat memeriksa template P3.';
          _checkingTemplate = false;
        });
      }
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
    if (_createdId != null) {
      return;
    }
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

  String? _missingContext(LeaderStandardWorkRef lsw) {
    if (lsw.qmsProfileId == null || lsw.qmsOperationalControlId == null) {
      return 'Leader Standard Work belum memiliki konteks QMS lengkap.';
    }
    if (lsw.employeeId == null) {
      return 'Leader Standard Work belum menetapkan pemimpin shift.';
    }
    if (lsw.organizationUnitId == null) {
      return 'Leader Standard Work belum menetapkan unit organisasi.';
    }
    if (lsw.teachingObjective?.trim().isEmpty ?? true) {
      return 'Leader Standard Work belum memiliki tujuan assessment.';
    }
    if (lsw.successCriteria?.trim().isEmpty ?? true) {
      return 'Leader Standard Work belum memiliki kriteria keberhasilan.';
    }
    if (lsw.evidenceExpectation?.trim().isEmpty ?? true) {
      return 'Leader Standard Work belum memiliki ekspektasi bukti.';
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final repository = ref.read(p3RepositoryProvider);
    if (repository == null) {
      return;
    }
    final createdId = _createdId;
    if (createdId == null) {
      final lsw = _lsw;
      final template = _template;
      final assessor = _assessor;
      setState(() {
        _lswFieldError = lsw == null
            ? 'Leader Standard Work wajib dipilih'
            : null;
        _templateError = template == null
            ? 'Template P3 wajib dipilih'
            : _templateError;
        _assessorError = assessor == null ? 'Assessor wajib dipilih' : null;
      });
      if (lsw == null ||
          template == null ||
          assessor == null ||
          _checkingTemplate ||
          _templateError != null) {
        return;
      }
      final contextError = _missingContext(lsw);
      if (contextError != null) {
        setState(() => _lswContextError = contextError);
        return;
      }
      final versionId = template.raw['current_version_id'] as String?;
      if (versionId == null || versionId.isEmpty) {
        setState(
          () => _templateError = 'Template belum memiliki versi terbit.',
        );
        return;
      }
      setState(() => _saving = true);
      try {
        await repository.createSchedule(
          P3ScheduleDraft(
            leaderEmployeeId: lsw.employeeId!,
            leaderStandardWorkId: lsw.id,
            templateVersionId: versionId,
            title: _titleController.text,
            scheduledStart: _scheduledStart,
            assessorUserId: assessor.id,
            organizationUnitId: lsw.organizationUnitId,
            qmsProfileId: lsw.qmsProfileId,
            qmsOperationalControlId: lsw.qmsOperationalControlId,
            assessmentObjective: lsw.teachingObjective,
            successCriteria: lsw.successCriteria,
            evidenceExpectation: lsw.evidenceExpectation,
          ),
        );
        _finish('Jadwal P3 dibuat dan dijadwalkan.');
      } on ScheduleCreateFailure catch (failure) {
        if (!mounted) {
          return;
        }
        final cause = failure.cause;
        final reason = cause is AppFailure
            ? cause.message
            : 'Jadwal P3 gagal dijadwalkan.';
        setState(() {
          _createdId = failure.scheduleId;
          _retryError =
              'Jadwal tersimpan sebagai draf, gagal dijadwalkan: $reason. Tekan Simpan untuk mencoba lagi.';
        });
      } on AppFailure catch (failure) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(failure.message)));
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tidak dapat menyimpan jadwal P3.')),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _saving = false);
        }
      }
      return;
    }
    setState(() {
      _saving = true;
      _retryError = null;
    });
    try {
      await repository.schedule(createdId);
      _finish('Jadwal P3 dijadwalkan.');
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() => _retryError = failure.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _retryError = 'Tidak dapat menjadwalkan jadwal P3.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _finish(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal P3 Baru')),
      body: Column(
        children: [
          Expanded(
            child: ScrollablePage(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const MobilePageHeader(
                    eyebrow: '06 / JADWAL P3',
                    title: 'Jadwal P3 baru',
                    description:
                        'Konteks QMS diambil dari Leader Standard Work.',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_retryError != null) ...[
                          _Warning(text: _retryError!),
                          const SizedBox(height: 12),
                        ],
                        _PickerField(
                          label: 'Leader Standard Work',
                          hint: 'Pilih Leader Standard Work',
                          value: _lswOption?.label,
                          error: _lswFieldError,
                          onTap: _createdId == null ? _pickLsw : null,
                        ),
                        if (_loadingLsw) ...[
                          const SizedBox(height: 6),
                          const LinearProgressIndicator(minHeight: 2),
                        ],
                        if (_lswContextError != null) ...[
                          const SizedBox(height: 8),
                          _Warning(text: _lswContextError!),
                        ],
                        const SizedBox(height: 14),
                        _PickerField(
                          label: 'Template P3',
                          hint: 'Pilih template P3',
                          value: _template?.label,
                          error: _templateError,
                          onTap: _createdId == null ? _pickTemplate : null,
                        ),
                        if (_checkingTemplate) ...[
                          const SizedBox(height: 6),
                          const LinearProgressIndicator(minHeight: 2),
                        ],
                        const SizedBox(height: 14),
                        TextField(
                          controller: _titleController,
                          enabled: _createdId == null,
                          textInputAction: TextInputAction.next,
                          decoration: _decoration(
                            label: 'Judul (opsional)',
                            hint: 'Mis. Coaching standar shift pagi',
                          ),
                        ),
                        const SizedBox(height: 14),
                        _PickerField(
                          label: 'Jadwal mulai',
                          hint: 'Pilih tanggal dan waktu',
                          value: formatDateTime(_scheduledStart),
                          onTap: _createdId == null ? _pickSchedule : null,
                        ),
                        const SizedBox(height: 14),
                        _PickerField(
                          label: 'Assessor',
                          hint: 'Pilih assessor',
                          value: _assessor?.label,
                          error: _assessorError,
                          onTap: _createdId == null ? _pickAssessor : null,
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
                    onPressed: _saving || _loadingLsw || _checkingTemplate
                        ? null
                        : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_createdId == null ? 'Simpan' : 'Jadwalkan Ulang'),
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

class _Warning extends StatelessWidget {
  const _Warning({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AimsColors.pending.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AimsColors.pending.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 16,
            color: AimsColors.pending,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AimsColors.pending,
              ),
            ),
          ),
        ],
      ),
    );
  }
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
  final VoidCallback? onTap;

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
