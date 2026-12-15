import 'dart:async';

import 'package:flutter/services.dart';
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
import '../../data/models/audit_plan_draft.dart';
import '../../data/models/finding.dart';
import '../../data/models/lookup_option.dart';
import 'audit_plan_draft_store.dart';

const _independenceStatement =
    'Tidak memiliki konflik kepentingan dengan auditee.';
const _competenceBasis =
    'Training auditor internal dan pengalaman audit sebelumnya.';

class AuditPlanWizardScreen extends ConsumerStatefulWidget {
  const AuditPlanWizardScreen({super.key});

  @override
  ConsumerState<AuditPlanWizardScreen> createState() =>
      _AuditPlanWizardScreenState();
}

class _AuditPlanWizardScreenState
    extends ConsumerState<AuditPlanWizardScreen> {
  final _title = TextEditingController();
  final _objective = TextEditingController();
  final _auditType = TextEditingController(text: 'internal');
  final _riskBasis = TextEditingController();
  final _processImportance = TextEditingController();
  final _previousResults = TextEditingController();
  final _scopeBasis = TextEditingController();
  final _changesAffectingQms = TextEditingController();
  final _auditCriteria = TextEditingController();
  final _location = TextEditingController();
  final _findingTitle = TextEditingController();
  final _findingDescription = TextEditingController();
  DateTime? _findingDueDate;
  DateTime? _initialPlannedStart;
  DateTime? _initialPlannedEnd;
  DateTime? _initialScheduleStart;
  DateTime? _initialScheduleEnd;

  int _step = 1;
  LookupOption? _programme;
  LookupOption? _unit;
  LookupOption? _lead;
  String? _isoVersionId;
  late DateTime _plannedStart;
  late DateTime _plannedEnd;
  late DateTime _scheduleStart;
  late DateTime _scheduleEnd;
  final List<_AuditorEntry> _auditors = [];
  final List<_ScopeEntry> _scopes = [];
  String? _stepError;
  AuditPlanCreateFailure? _failure;
  bool _saving = false;
  AuditPlanDraftStore? _draftStore;
  Timer? _saveTimer;
  bool _draftLoaded = false;
  bool _draftActive = true;
  bool _draftRestored = false;

  List<TextEditingController> get _controllers => [
    _title,
    _objective,
    _auditType,
    _riskBasis,
    _processImportance,
    _previousResults,
    _scopeBasis,
    _changesAffectingQms,
    _auditCriteria,
    _location,
    _findingTitle,
    _findingDescription,
  ];

  void _setInitialDates() {
    final now = DateTime.now();
    _plannedStart = DateTime(now.year, now.month, now.day + 1);
    _plannedEnd = _plannedStart.add(const Duration(days: 4));
    _scheduleStart = DateTime(now.year, now.month, now.day + 1, 8);
    _scheduleEnd = _scheduleStart.add(const Duration(hours: 4));
    _initialPlannedStart = _plannedStart;
    _initialPlannedEnd = _plannedEnd;
    _initialScheduleStart = _scheduleStart;
    _initialScheduleEnd = _scheduleEnd;
  }

  @override
  void initState() {
    super.initState();
    _setInitialDates();
    _draftStore = ref.read(auditPlanDraftStoreProvider);
    for (final controller in _controllers) {
      controller.addListener(_onFieldChanged);
    }
    unawaited(_restoreDraft());
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    if (_draftActive && _draftLoaded && _hasDraftContent()) {
      final store = _draftStore;
      if (store != null) {
        unawaited(store.save(_snapshot()));
      }
    }
    for (final controller in _controllers) {
      controller.removeListener(_onFieldChanged);
      controller.dispose();
    }
    super.dispose();
  }

  void _onFieldChanged() {
    if (_draftLoaded) {
      _scheduleDraftSave();
    }
  }

  bool _hasDraftContent() {
    if (_step != 1) {
      return true;
    }
    if (_programme != null ||
        _unit != null ||
        _lead != null ||
        _isoVersionId != null ||
        _findingDueDate != null ||
        _auditors.isNotEmpty ||
        _scopes.isNotEmpty ||
        _auditType.text.trim() != 'internal' ||
        _plannedStart != _initialPlannedStart ||
        _plannedEnd != _initialPlannedEnd ||
        _scheduleStart != _initialScheduleStart ||
        _scheduleEnd != _initialScheduleEnd) {
      return true;
    }
    return [
      _title,
      _objective,
      _riskBasis,
      _processImportance,
      _previousResults,
      _scopeBasis,
      _changesAffectingQms,
      _auditCriteria,
      _location,
      _findingTitle,
      _findingDescription,
    ].any((controller) => controller.text.trim().isNotEmpty);
  }

  AuditPlanDraftSnapshot _snapshot() => AuditPlanDraftSnapshot(
    step: _step,
    title: _title.text,
    objective: _objective.text,
    auditType: _auditType.text,
    riskBasis: _riskBasis.text,
    processImportance: _processImportance.text,
    previousResults: _previousResults.text,
    scopeBasis: _scopeBasis.text,
    changesAffectingQms: _changesAffectingQms.text,
    auditCriteria: _auditCriteria.text,
    location: _location.text,
    findingTitle: _findingTitle.text,
    findingDescription: _findingDescription.text,
    programme: _programme,
    unit: _unit,
    lead: _lead,
    isoVersionId: _isoVersionId,
    plannedStart: _plannedStart,
    plannedEnd: _plannedEnd,
    scheduleStart: _scheduleStart,
    scheduleEnd: _scheduleEnd,
    findingDueDate: _findingDueDate,
    auditors: [
      for (final entry in _auditors)
        AuditPlanDraftAuditor(
          draft: entry.draft,
          userLabel: entry.userLabel,
          employeeLabel: entry.employeeLabel,
        ),
    ],
    scopes: [
      for (final entry in _scopes)
        AuditPlanDraftScope(draft: entry.draft, unitLabel: entry.unitLabel),
    ],
  );

  Future<void> _restoreDraft() async {
    final store = _draftStore;
    AuditPlanDraftSnapshot? snapshot;
    try {
      snapshot = store == null ? null : await store.load();
    } catch (_) {
      snapshot = null;
    }
    if (!mounted) {
      return;
    }
    if (snapshot == null) {
      _draftLoaded = true;
      return;
    }
    final restored = snapshot;
    setState(() {
      _title.text = restored.title;
      _objective.text = restored.objective;
      _auditType.text = restored.auditType;
      _riskBasis.text = restored.riskBasis;
      _processImportance.text = restored.processImportance;
      _previousResults.text = restored.previousResults;
      _scopeBasis.text = restored.scopeBasis;
      _changesAffectingQms.text = restored.changesAffectingQms;
      _auditCriteria.text = restored.auditCriteria;
      _location.text = restored.location;
      _findingTitle.text = restored.findingTitle;
      _findingDescription.text = restored.findingDescription;
      _programme = restored.programme;
      _unit = restored.unit;
      _lead = restored.lead;
      _isoVersionId = restored.isoVersionId;
      _plannedStart = restored.plannedStart;
      _plannedEnd = restored.plannedEnd;
      _scheduleStart = restored.scheduleStart;
      _scheduleEnd = restored.scheduleEnd;
      _findingDueDate = restored.findingDueDate;
      _auditors
        ..clear()
        ..addAll([
          for (final auditor in restored.auditors)
            _AuditorEntry(
              draft: auditor.draft,
              userLabel: auditor.userLabel,
              employeeLabel: auditor.employeeLabel,
            ),
        ]);
      _scopes
        ..clear()
        ..addAll([
          for (final scope in restored.scopes)
            _ScopeEntry(draft: scope.draft, unitLabel: scope.unitLabel),
        ]);
      _step = restored.step < 1
          ? 1
          : restored.step > 3
          ? 3
          : restored.step;
      _stepError = null;
      _failure = null;
      _draftLoaded = true;
      _draftRestored = true;
    });
  }

  void _scheduleDraftSave() {
    if (!_draftLoaded || !_draftActive) {
      return;
    }
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), _saveDraftNow);
  }

  Future<void> _saveDraftNow() async {
    if (!_draftLoaded || !_draftActive || !_hasDraftContent()) {
      return;
    }
    final store = _draftStore;
    if (store == null) {
      return;
    }
    try {
      await store.save(_snapshot());
    } catch (_) {}
  }

  Future<void> _discardDraft() async {
    _saveTimer?.cancel();
    try {
      await _draftStore?.clear();
    } catch (_) {}
    if (!mounted) {
      return;
    }
    setState(() {
      _draftLoaded = false;
      _step = 1;
      _stepError = null;
      _failure = null;
      _saving = false;
      _draftRestored = false;
      _programme = null;
      _unit = null;
      _lead = null;
      _isoVersionId = null;
      _findingDueDate = null;
      _title.clear();
      _objective.clear();
      _auditType.text = 'internal';
      _riskBasis.clear();
      _processImportance.clear();
      _previousResults.clear();
      _scopeBasis.clear();
      _changesAffectingQms.clear();
      _auditCriteria.clear();
      _location.clear();
      _findingTitle.clear();
      _findingDescription.clear();
      _auditors.clear();
      _scopes.clear();
      _setInitialDates();
      _draftLoaded = true;
      _draftActive = true;
    });
  }

  Future<void> _next() async {
    if (_step == 1) {
      final missing = _missingPlanFields();
      if (missing.isNotEmpty) {
        setState(() => _stepError = 'Lengkapi: ${missing.join(', ')}.');
        return;
      }
      if (!await _loadIsoVersion()) {
        return;
      }
      setState(() {
        _step = 2;
        _stepError = null;
      });
      _scheduleDraftSave();
      return;
    }
    if (_step == 2) {
      final error = _step2Error();
      if (error != null) {
        setState(() => _stepError = error);
        return;
      }
      setState(() {
        _step = 3;
        _stepError = null;
      });
      _scheduleDraftSave();
    }
  }

  Future<void> _back() async {
    if (_step == 1) {
      _saveTimer?.cancel();
      await _saveDraftNow();
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _step -= 1;
      _stepError = null;
    });
    _scheduleDraftSave();
  }

  Future<bool> _loadIsoVersion() async {
    if (_isoVersionId != null) {
      return true;
    }
    final qmsProfileId = _programme?.raw['qms_profile_id'] as String?;
    if (qmsProfileId == null) {
      setState(() => _stepError = 'Programme belum memiliki QMS profile.');
      return false;
    }
    try {
      final profile = await ref
          .read(lookupRepositoryProvider)
          .raw('/qms-profiles', qmsProfileId);
      final version = profile['iso_standard_version_id'] as String?;
      if (version == null || version.isEmpty) {
        setState(() => _stepError = 'QMS profile belum memiliki standar ISO.');
        return false;
      }
      _isoVersionId = version;
      _scheduleDraftSave();
      return true;
    } on AppFailure catch (failure) {
      setState(() => _stepError = failure.message);
      return false;
    } catch (_) {
      setState(
        () => _stepError = 'Tidak dapat memuat QMS profile programme.',
      );
      return false;
    }
  }

  List<String> _missingPlanFields() {
    final missing = <String>[];
    if (_programme == null) missing.add('programme');
    if (_title.text.trim().isEmpty) missing.add('judul');
    if (_objective.text.trim().length < 20) missing.add('tujuan (min. 20)');
    if (_auditType.text.trim().isEmpty) missing.add('jenis audit');
    if (_riskBasis.text.trim().length < 20) {
      missing.add('dasar risiko (min. 20)');
    }
    if (_processImportance.text.trim().length < 20) {
      missing.add('kepentingan proses (min. 20)');
    }
    if (_previousResults.text.trim().length < 20) {
      missing.add('hasil sebelumnya (min. 20)');
    }
    if (_scopeBasis.text.trim().length < 20) {
      missing.add('dasar scope (min. 20)');
    }
    if (_changesAffectingQms.text.trim().length < 20) {
      missing.add('perubahan QMS (min. 20)');
    }
    if (_auditCriteria.text.trim().length < 20) {
      missing.add('kriteria audit (min. 20)');
    }
    if (_unit == null) missing.add('unit organisasi');
    if (_lead == null) missing.add('lead auditor');
    if (!_plannedEnd.isAfter(_plannedStart)) missing.add('tanggal selesai');
    return missing;
  }

  String? _step2Error() {
    if (_isoVersionId == null) {
      return 'Programme belum memiliki QMS profile.';
    }
    if (_scopes.isEmpty) {
      return 'Tambahkan minimal satu scope audit.';
    }
    if (_auditors.isEmpty) {
      return 'Tambahkan minimal satu auditor.';
    }
    final leadId = _lead!.id;
    if (!_auditors.any((entry) => entry.draft.userId == leadId)) {
      return 'Auditor lead harus ada di tim.';
    }
    return null;
  }

  String? _findingError() {
    final hasTitle = _findingTitle.text.trim().isNotEmpty;
    final hasDescription = _findingDescription.text.trim().isNotEmpty;
    if (!hasTitle && !hasDescription && _findingDueDate == null) {
      return null;
    }
    if (hasTitle && hasDescription) {
      return null;
    }
    return 'Lengkapi judul dan deskripsi temuan, atau kosongkan bagian Temuan.';
  }

  AuditPlanDraft _planDraft() {
    final findingTitle = _findingTitle.text.trim();
    final findingDescription = _findingDescription.text.trim();
    return AuditPlanDraft(
      auditProgramId: _programme!.id,
      title: _title.text.trim(),
      objective: _objective.text.trim(),
      auditType: _auditType.text.trim(),
      organizationUnitId: _unit!.id,
      plannedStart: _plannedStart,
      plannedEnd: _plannedEnd,
      leadAuditorUserId: _lead!.id,
      riskBasis: _riskBasis.text.trim(),
      processImportance: _processImportance.text.trim(),
      previousResultsSummary: _previousResults.text.trim(),
      scopeBasis: _scopeBasis.text.trim(),
      changesAffectingQms: _changesAffectingQms.text.trim(),
      auditCriteria: _auditCriteria.text.trim(),
      finding: findingTitle.isEmpty || findingDescription.isEmpty
          ? null
          : FindingDraft(
              title: findingTitle,
              description: findingDescription,
              dueDate: _findingDueDate == null
                  ? null
                  : _dateOnly(_findingDueDate!),
            ),
    );
  }

  List<AuditAuditorDraft> _auditorDrafts() => [
    for (final entry in _auditors)
      AuditAuditorDraft(
        userId: entry.draft.userId,
        employeeId: entry.draft.employeeId,
        auditorRole: entry.draft.auditorRole,
        isLead: entry.draft.userId == _lead!.id,
        independenceConfirmed: true,
        independenceStatement: entry.draft.independenceStatement,
        competenceBasis: entry.draft.competenceBasis,
      ),
  ];

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    final findingError = _findingError();
    if (findingError != null) {
      setState(() => _stepError = findingError);
      return;
    }
    final repository = ref.read(auditPlanRepositoryProvider);
    if (repository == null) {
      return;
    }
    final scopes = [for (final entry in _scopes) entry.draft];
    final auditors = _auditorDrafts();
    final schedule = AuditScheduleDraft(
      scheduledStart: _scheduleStart,
      scheduledEnd: _scheduleEnd,
      location: _location.text.trim(),
    );
    setState(() {
      _saving = true;
      _stepError = null;
    });
    try {
      final failure = _failure;
      final detail = failure == null
          ? await repository.createStartable(
              _planDraft(),
              scopes: scopes,
              auditors: auditors,
              schedule: schedule,
            )
          : await repository.resumeStartable(
              failure,
              scopes: scopes,
              auditors: auditors,
              schedule: schedule,
            );
      _draftActive = false;
      _saveTimer?.cancel();
      try {
        await _draftStore?.clear();
      } catch (_) {}
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rencana audit dibuat dan dijadwalkan.')),
      );
      Navigator.of(context).pop(detail.id);
    } on AuditPlanCreateFailure catch (failure) {
      if (!mounted) {
        return;
      }
      setState(() {
        _failure = failure;
        _stepError = _failureMessage(failure);
      });
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() => _stepError = failure.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _stepError = 'Tidak dapat menyimpan rencana audit.');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
        _scheduleDraftSave();
      }
    }
  }

  String _failureMessage(AuditPlanCreateFailure failure) => switch (failure
      .step) {
    'scope' => 'Scope gagal disimpan. Coba lagi.',
    'auditor' => 'Tim auditor gagal disimpan. Coba lagi.',
    'schedule' => 'Jadwal gagal disimpan. Coba lagi.',
    'plan' => 'Rencana gagal dipublikasikan. Coba lagi.',
    'schedule-transition' => 'Jadwal gagal dikonfirmasi. Coba lagi.',
    _ => 'Rencana dibuat tetapi detail gagal dimuat. Coba lagi.',
  };

  Future<void> _pickProgramme() async {
    final option = await showLookupSheet(
      context,
      path: '/audit-programs',
      title: 'Pilih programme audit',
    );
    if (option != null && mounted) {
      setState(() {
        _programme = option;
        _isoVersionId = null;
        _stepError = null;
      });
      _scheduleDraftSave();
    }
  }

  Future<void> _pickUnit() async {
    final option = await showLookupSheet(
      context,
      path: '/organization-units',
      title: 'Pilih unit',
    );
    if (option != null && mounted) {
      setState(() {
        _unit = option;
        _stepError = null;
      });
      _scheduleDraftSave();
    }
  }

  Future<void> _pickLead() async {
    final option = await showLookupSheet(
      context,
      path: '/users',
      title: 'Pilih lead auditor',
    );
    if (option != null && mounted) {
      setState(() {
        _lead = option;
        _stepError = null;
      });
      _scheduleDraftSave();
    }
  }

  Future<void> _pickPlannedDate({required bool start}) async {
    final current = start ? _plannedStart : _plannedEnd;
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
        _plannedEnd = date;
      }
    });
    _scheduleDraftSave();
  }

  Future<void> _pickScheduleDate({required bool start}) async {
    final current = start ? _scheduleStart : _scheduleEnd;
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) {
      return;
    }
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (start) {
        _scheduleStart = value;
      } else {
        _scheduleEnd = value;
      }
    });
    _scheduleDraftSave();
  }

  Future<void> _pickFindingDueDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _findingDueDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date != null && mounted) {
      setState(() => _findingDueDate = date);
      _scheduleDraftSave();
    }
  }

  Future<void> _addAuditor() async {
    final entry = await showModalBottomSheet<_AuditorEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AimsColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
      ),
      builder: (context) => const FractionallySizedBox(
        heightFactor: 0.8,
        child: _AuditorSheet(),
      ),
    );
    if (entry != null && mounted) {
      HapticFeedback.selectionClick();
      setState(() {
        _auditors.add(entry);
        _stepError = null;
      });
      _scheduleDraftSave();
    }
  }

  void _removeAuditor(int index) {
    HapticFeedback.selectionClick();
    setState(() => _auditors.removeAt(index));
    _scheduleDraftSave();
  }

  Future<void> _addScope() async {
    final isoVersionId = _isoVersionId;
    if (isoVersionId == null) {
      setState(() => _stepError = 'Programme belum memiliki QMS profile.');
      return;
    }
    final entry = await showModalBottomSheet<_ScopeEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AimsColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
      ),
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.7,
        child: _ScopeSheet(isoVersionId: isoVersionId),
      ),
    );
    if (entry != null && mounted) {
      HapticFeedback.selectionClick();
      setState(() {
        _scopes.add(entry);
        _stepError = null;
      });
      _scheduleDraftSave();
    }
  }

  void _removeScope(int index) {
    HapticFeedback.selectionClick();
    setState(() => _scopes.removeAt(index));
    _scheduleDraftSave();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rencana Audit Baru')),
      body: Column(
        children: [
          Expanded(
            child: ScrollablePage(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_draftRestored)
                    Container(
                      key: const ValueKey('draft-restored-banner'),
                      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AimsColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AimsColors.border),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text('Draft dipulihkan'),
                          ),
                          TextButton(
                            onPressed: _saving ? null : _discardDraft,
                            child: const Text('Buang draft'),
                          ),
                        ],
                      ),
                    ),
                  MobilePageHeader(
                    eyebrow: '0$_step / 03',
                    title: _stepTitle,
                    description: _stepDescription,
                  ),
                  if (_stepError != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: _StepError(
                        message: _stepError!,
                        onRetry: _failure == null ? null : _submit,
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: switch (_step) {
                      1 => _stepOne(),
                      2 => _stepTwo(),
                      _ => _stepThree(),
                    },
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
                    onPressed: _saving ? null : _back,
                    child: Text(_step == 1 ? 'Batal' : 'Kembali'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving
                        ? null
                        : _step == 3
                        ? _submit
                        : _next,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_step == 3 ? 'Simpan' : 'Lanjut'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String get _stepTitle => switch (_step) {
    1 => 'Rencana audit',
    2 => 'Tim & scope',
    _ => 'Jadwal audit',
  };

  String get _stepDescription => switch (_step) {
    1 => 'Programme, tujuan, dan dasar risiko.',
    2 => 'Auditor, unit, dan batas audit.',
    _ => 'Waktu pelaksanaan dan ringkasan rencana.',
  };

  Widget _stepOne() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PickerField(
          label: 'Programme',
          hint: 'Pilih programme',
          value: _programme?.label,
          onTap: _pickProgramme,
        ),
        const SizedBox(height: 14),
        _textField(_title, 'Judul', key: 'audit-title'),
        const SizedBox(height: 14),
        _textField(
          _objective,
          'Tujuan (min. 20 karakter)',
          key: 'audit-objective',
          maxLines: 3,
        ),
        const SizedBox(height: 14),
        _textField(_auditType, 'Jenis audit', key: 'audit-type'),
        const SizedBox(height: 14),
        _PickerField(
          label: 'Unit organisasi',
          hint: 'Pilih unit organisasi',
          value: _unit?.label,
          onTap: _pickUnit,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _PickerField(
                label: 'Mulai rencana',
                hint: 'Pilih tanggal',
                value: formatDate(_plannedStart),
                onTap: () => _pickPlannedDate(start: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PickerField(
                label: 'Selesai rencana',
                hint: 'Pilih tanggal',
                value: formatDate(_plannedEnd),
                onTap: () => _pickPlannedDate(start: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _PickerField(
          label: 'Lead auditor',
          hint: 'Pilih lead auditor',
          value: _lead?.label,
          onTap: _pickLead,
        ),
        const SizedBox(height: 14),
        _textField(
          _riskBasis,
          'Dasar risiko (min. 20 karakter)',
          key: 'audit-risk-basis',
          maxLines: 3,
        ),
        const SizedBox(height: 14),
        _textField(
          _processImportance,
          'Kepentingan proses (min. 20 karakter)',
          key: 'audit-process-importance',
          maxLines: 3,
        ),
        const SizedBox(height: 14),
        _textField(
          _previousResults,
          'Hasil audit sebelumnya (min. 20 karakter)',
          key: 'audit-previous-results',
          maxLines: 3,
        ),
        const SizedBox(height: 14),
        _textField(
          _scopeBasis,
          'Dasar scope (min. 20 karakter)',
          key: 'audit-scope-basis',
          maxLines: 3,
        ),
        const SizedBox(height: 14),
        _textField(
          _changesAffectingQms,
          'Perubahan yang memengaruhi QMS (min. 20 karakter)',
          key: 'audit-changes',
          maxLines: 3,
        ),
        const SizedBox(height: 14),
        _textField(
          _auditCriteria,
          'Kriteria audit (min. 20 karakter)',
          key: 'audit-criteria',
          maxLines: 3,
        ),
      ],
    );
  }

  Widget _stepTwo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Tim auditor',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: _addAuditor,
              icon: const Icon(Icons.person_add_alt, size: 18),
              label: const Text('Tambah auditor'),
            ),
          ],
        ),
        if (_auditors.isEmpty)
          Text(
            'Belum ada auditor. Lead auditor wajib ada di tim.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        for (var index = 0; index < _auditors.length; index++) ...[
          if (index > 0) const SizedBox(height: 8),
          _EntryCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _auditors[index].userLabel,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          if (_auditors[index].draft.userId == _lead?.id)
                            const _LeadChip(),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_auditors[index].employeeLabel} · ${_auditors[index].draft.auditorRole}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _removeAuditor(index),
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: 'Hapus auditor',
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'Scope audit',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: _addScope,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah scope'),
            ),
          ],
        ),
        if (_scopes.isEmpty)
          Text(
            'Belum ada scope. Tambahkan minimal satu unit.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        for (var index = 0; index < _scopes.length; index++) ...[
          if (index > 0) const SizedBox(height: 8),
          _EntryCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _scopes[index].unitLabel,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _scopes[index].draft.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _removeScope(index),
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: 'Hapus scope',
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          _isoVersionId == null
              ? 'Standar ISO: memuat…'
              : 'Standar ISO: sesuai programme',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _stepThree() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _EntryCard(
          child: Column(
            children: [
              _SummaryRow('Programme', _programme?.label ?? '-'),
              const Divider(height: 16),
              _SummaryRow('Lead auditor', _lead?.label ?? '-'),
              const Divider(height: 16),
              _SummaryRow('Tim', '${_auditors.length} auditor'),
              const Divider(height: 16),
              _SummaryRow('Scope', '${_scopes.length} scope'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _PickerField(
                label: 'Jadwal mulai',
                hint: 'Pilih tanggal',
                value: formatDateTime(_scheduleStart),
                onTap: () => _pickScheduleDate(start: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PickerField(
                label: 'Jadwal selesai',
                hint: 'Pilih tanggal',
                value: formatDateTime(_scheduleEnd),
                onTap: () => _pickScheduleDate(start: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _textField(
          _location,
          'Lokasi',
          key: 'schedule-location',
          hint: 'Mis. Ruang rapat produksi',
        ),
        const SizedBox(height: 18),
        _EntryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Temuan (opsional)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Tautkan satu temuan awal ke rencana ini. Kosongkan jika belum ada.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              _textField(
                _findingTitle,
                'Judul temuan',
                key: 'finding-title',
                hint: 'Mis. Kebocoran line 2',
              ),
              const SizedBox(height: 10),
              _textField(
                _findingDescription,
                'Deskripsi temuan',
                key: 'finding-description',
                maxLines: 3,
                hint: 'Kondisi yang ditemukan di lapangan',
              ),
              const SizedBox(height: 10),
              _PickerField(
                label: 'Jatuh tempo temuan',
                hint: 'Pilih tanggal',
                value: _findingDueDate == null
                    ? null
                    : formatDate(_findingDueDate!),
                onTap: _pickFindingDueDate,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Simpan untuk membuat rencana, menetapkan tim dan scope, lalu menjadwalkannya.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    required String key,
    int maxLines = 1,
    String? hint,
  }) {
    return TextField(
      key: Key(key),
      controller: controller,
      maxLines: maxLines,
      textInputAction:
          maxLines == 1 ? TextInputAction.next : TextInputAction.newline,
      decoration: _decoration(label: label, hint: hint ?? ''),
    );
  }
}

String _dateOnly(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

class _AuditorEntry {
  const _AuditorEntry({    required this.draft,
    required this.userLabel,
    required this.employeeLabel,
  });

  final AuditAuditorDraft draft;
  final String userLabel;
  final String employeeLabel;
}

class _ScopeEntry {
  const _ScopeEntry({required this.draft, required this.unitLabel});

  final AuditScopeDraft draft;
  final String unitLabel;
}

class _AuditorSheet extends StatefulWidget {
  const _AuditorSheet();

  @override
  State<_AuditorSheet> createState() => _AuditorSheetState();
}

class _AuditorSheetState extends State<_AuditorSheet> {
  final _role = TextEditingController(text: 'Auditor');
  final _statement = TextEditingController(text: _independenceStatement);
  final _competence = TextEditingController(text: _competenceBasis);
  LookupOption? _user;
  LookupOption? _employee;
  bool _confirmed = false;
  String? _error;

  @override
  void dispose() {
    _role.dispose();
    _statement.dispose();
    _competence.dispose();
    super.dispose();
  }

  Future<void> _pickUser() async {
    final option = await showLookupSheet(
      context,
      path: '/users',
      title: 'Pilih pengguna',
    );
    if (option != null && mounted) {
      setState(() {
        _user = option;
        _error = null;
      });
    }
  }

  Future<void> _pickEmployee() async {
    final option = await showLookupSheet(
      context,
      path: '/employees',
      title: 'Pilih employee',
    );
    if (option != null && mounted) {
      setState(() {
        _employee = option;
        _error = null;
      });
    }
  }

  void _add() {
    final user = _user;
    final employee = _employee;
    if (user == null ||
        employee == null ||
        _role.text.trim().isEmpty ||
        _statement.text.trim().isEmpty ||
        _competence.text.trim().isEmpty) {
      setState(
        () => _error =
            'Pengguna, employee, peran, pernyataan independensi, dan dasar kompetensi wajib diisi.',
      );
      return;
    }
    if (!_confirmed) {
      setState(() => _error = 'Konfirmasi independensi auditor wajib dicentang.');
      return;
    }
    Navigator.of(context).pop(
      _AuditorEntry(
        userLabel: user.label,
        employeeLabel: employee.label,
        draft: AuditAuditorDraft(
          userId: user.id,
          employeeId: employee.id,
          auditorRole: _role.text.trim(),
          isLead: false,
          independenceConfirmed: _confirmed,
          independenceStatement: _statement.text.trim(),
          competenceBasis: _competence.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const MobilePageHeader(
          eyebrow: 'AUDITOR',
          title: 'Tambah auditor',
          description: 'Pilih pengguna dan employee pendampingnya.',
        ),
        Expanded(
          child: ScrollablePage(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AimsColors.nonComply,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                _PickerField(
                  label: 'Pengguna',
                  hint: 'Pilih pengguna',
                  value: _user?.label,
                  onTap: _pickUser,
                ),
                const SizedBox(height: 14),
                _PickerField(
                  label: 'Employee',
                  hint: 'Pilih employee',
                  value: _employee?.label,
                  onTap: _pickEmployee,
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('auditor-role'),
                  controller: _role,
                  decoration: _decoration(label: 'Peran auditor', hint: ''),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('auditor-independence-statement'),
                  controller: _statement,
                  maxLines: 3,
                  decoration: _decoration(
                    label: 'Pernyataan independensi',
                    hint: '',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('auditor-competence'),
                  controller: _competence,
                  maxLines: 3,
                  decoration: _decoration(
                    label: 'Dasar kompetensi',
                    hint: '',
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  key: const Key('auditor-independence-confirm'),
                  value: _confirmed,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'Saya menyatakan auditor ini independen dan kompeten.',
                  ),
                  onChanged: (value) => setState(() {
                    _confirmed = value ?? false;
                    _error = null;
                  }),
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
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _add,
                  child: const Text('Tambah'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScopeSheet extends StatefulWidget {
  const _ScopeSheet({required this.isoVersionId});

  final String isoVersionId;

  @override
  State<_ScopeSheet> createState() => _ScopeSheetState();
}

class _ScopeSheetState extends State<_ScopeSheet> {
  final _description = TextEditingController();
  LookupOption? _unit;
  String? _error;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickUnit() async {
    final option = await showLookupSheet(
      context,
      path: '/organization-units',
      title: 'Pilih unit scope',
    );
    if (option != null && mounted) {
      setState(() {
        _unit = option;
        _error = null;
      });
    }
  }

  void _add() {
    final unit = _unit;
    if (unit == null || _description.text.trim().length < 20) {
      setState(
        () => _error = 'Unit dan deskripsi (min. 20 karakter) wajib diisi.',
      );
      return;
    }
    Navigator.of(context).pop(
      _ScopeEntry(
        unitLabel: unit.label,
        draft: AuditScopeDraft(
          organizationUnitId: unit.id,
          isoStandardVersionId: widget.isoVersionId,
          description: _description.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const MobilePageHeader(
          eyebrow: 'SCOPE',
          title: 'Tambah scope audit',
          description: 'Batasi unit dan jelaskan cakupan audit.',
        ),
        Expanded(
          child: ScrollablePage(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AimsColors.nonComply,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                _PickerField(
                  label: 'Unit',
                  hint: 'Pilih unit scope',
                  value: _unit?.label,
                  onTap: _pickUnit,
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('scope-description'),
                  controller: _description,
                  maxLines: 3,
                  decoration: _decoration(
                    label: 'Deskripsi (min. 20 karakter)',
                    hint: 'Mis. Lini produksi inject dan dokumentasinya.',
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
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _add,
                  child: const Text('Tambah'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.hint,
    required this.onTap,
    this.value,
  });

  final String label;
  final String hint;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null && value!.trim().isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: _decoration(label: label, hint: '').copyWith(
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

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AimsColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AimsColors.border),
      ),
      child: child,
    );
  }
}

class _LeadChip extends StatelessWidget {
  const _LeadChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AimsColors.navy.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Lead',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AimsColors.navy,
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Expanded(
          child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}

class _StepError extends StatelessWidget {
  const _StepError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: AimsColors.nonComply.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AimsColors.nonComply.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline,
            size: 16,
            color: AimsColors.nonComply,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AimsColors.nonComply,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text('Coba lagi'),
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
