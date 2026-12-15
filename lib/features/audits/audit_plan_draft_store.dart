import '../../core/storage/local_store.dart';
import '../../data/models/audit_plan_draft.dart';
import '../../data/models/lookup_option.dart';

const auditPlanDraftVersion = 1;

class AuditPlanDraftAuditor {
  const AuditPlanDraftAuditor({
    required this.draft,
    required this.userLabel,
    required this.employeeLabel,
  });

  factory AuditPlanDraftAuditor.fromJson(Map<String, dynamic> json) {
    final draft = json['draft'];
    if (draft is! Map) {
      throw const FormatException('Invalid auditor draft');
    }
    final map = Map<String, dynamic>.from(draft);
    return AuditPlanDraftAuditor(
      draft: AuditAuditorDraft(
        userId: _requiredString(map, 'user_id'),
        employeeId: _requiredString(map, 'employee_id'),
        auditorRole: _requiredString(map, 'auditor_role'),
        isLead: _requiredBool(map, 'is_lead'),
        independenceConfirmed: _requiredBool(map, 'independence_confirmed'),
        independenceStatement: _requiredString(map, 'independence_statement'),
        competenceBasis: _requiredString(map, 'competence_basis'),
      ),
      userLabel: _requiredString(json, 'user_label'),
      employeeLabel: _requiredString(json, 'employee_label'),
    );
  }

  final AuditAuditorDraft draft;
  final String userLabel;
  final String employeeLabel;

  Map<String, dynamic> toJson() => {
    'draft': draft.toJson(),
    'user_label': userLabel,
    'employee_label': employeeLabel,
  };
}

class AuditPlanDraftScope {
  const AuditPlanDraftScope({
    required this.draft,
    required this.unitLabel,
  });

  factory AuditPlanDraftScope.fromJson(Map<String, dynamic> json) {
    final draft = json['draft'];
    if (draft is! Map) {
      throw const FormatException('Invalid scope draft');
    }
    final map = Map<String, dynamic>.from(draft);
    return AuditPlanDraftScope(
      draft: AuditScopeDraft(
        organizationUnitId: _requiredString(map, 'organization_unit_id'),
        isoStandardVersionId: _requiredString(map, 'iso_standard_version_id'),
        description: _requiredString(map, 'description'),
      ),
      unitLabel: _requiredString(json, 'unit_label'),
    );
  }

  final AuditScopeDraft draft;
  final String unitLabel;

  Map<String, dynamic> toJson() => {
    'draft': draft.toJson(),
    'unit_label': unitLabel,
  };
}

class AuditPlanDraftSnapshot {
  const AuditPlanDraftSnapshot({
    required this.step,
    required this.title,
    required this.objective,
    required this.auditType,
    required this.riskBasis,
    required this.processImportance,
    required this.previousResults,
    required this.scopeBasis,
    required this.changesAffectingQms,
    required this.auditCriteria,
    required this.location,
    required this.findingTitle,
    required this.findingDescription,
    required this.programme,
    required this.unit,
    required this.lead,
    required this.isoVersionId,
    required this.plannedStart,
    required this.plannedEnd,
    required this.scheduleStart,
    required this.scheduleEnd,
    required this.findingDueDate,
    required this.auditors,
    required this.scopes,
    this.savedAt,
  });

  factory AuditPlanDraftSnapshot.fromJson(Map<String, dynamic> json) {
    if (json['version'] != auditPlanDraftVersion) {
      throw const FormatException('Unsupported draft version');
    }
    final step = json['step'];
    if (step is! int) {
      throw const FormatException('Invalid step');
    }
    final auditors = json['auditors'];
    if (auditors is! List) {
      throw const FormatException('Invalid auditors');
    }
    final scopes = json['scopes'];
    if (scopes is! List) {
      throw const FormatException('Invalid scopes');
    }
    return AuditPlanDraftSnapshot(
      step: step,
      title: _requiredString(json, 'title'),
      objective: _requiredString(json, 'objective'),
      auditType: _requiredString(json, 'audit_type'),
      riskBasis: _requiredString(json, 'risk_basis'),
      processImportance: _requiredString(json, 'process_importance'),
      previousResults: _requiredString(json, 'previous_results'),
      scopeBasis: _requiredString(json, 'scope_basis'),
      changesAffectingQms: _requiredString(json, 'changes_affecting_qms'),
      auditCriteria: _requiredString(json, 'audit_criteria'),
      location: _requiredString(json, 'location'),
      findingTitle: _requiredString(json, 'finding_title'),
      findingDescription: _requiredString(json, 'finding_description'),
      programme: _optionFromJson(json['programme']),
      unit: _optionFromJson(json['unit']),
      lead: _optionFromJson(json['lead']),
      isoVersionId: _optionalString(json, 'iso_version_id'),
      plannedStart: _requiredDate(json['planned_start']),
      plannedEnd: _requiredDate(json['planned_end']),
      scheduleStart: _requiredDate(json['schedule_start']),
      scheduleEnd: _requiredDate(json['schedule_end']),
      findingDueDate: _optionalDate(json['finding_due_date']),
      auditors: [
        for (final item in auditors)
          if (item is Map)
            AuditPlanDraftAuditor.fromJson(Map<String, dynamic>.from(item))
          else
            throw const FormatException('Invalid auditor'),
      ],
      scopes: [
        for (final item in scopes)
          if (item is Map)
            AuditPlanDraftScope.fromJson(Map<String, dynamic>.from(item))
          else
            throw const FormatException('Invalid scope'),
      ],
      savedAt: _optionalDate(json['saved_at']),
    );
  }

  final int step;
  final String title;
  final String objective;
  final String auditType;
  final String riskBasis;
  final String processImportance;
  final String previousResults;
  final String scopeBasis;
  final String changesAffectingQms;
  final String auditCriteria;
  final String location;
  final String findingTitle;
  final String findingDescription;
  final LookupOption? programme;
  final LookupOption? unit;
  final LookupOption? lead;
  final String? isoVersionId;
  final DateTime plannedStart;
  final DateTime plannedEnd;
  final DateTime scheduleStart;
  final DateTime scheduleEnd;
  final DateTime? findingDueDate;
  final List<AuditPlanDraftAuditor> auditors;
  final List<AuditPlanDraftScope> scopes;
  final DateTime? savedAt;

  Map<String, dynamic> toJson() => {
    'version': auditPlanDraftVersion,
    'step': step,
    'title': title,
    'objective': objective,
    'audit_type': auditType,
    'risk_basis': riskBasis,
    'process_importance': processImportance,
    'previous_results': previousResults,
    'scope_basis': scopeBasis,
    'changes_affecting_qms': changesAffectingQms,
    'audit_criteria': auditCriteria,
    'location': location,
    'finding_title': findingTitle,
    'finding_description': findingDescription,
    'programme': _optionToJson(programme),
    'unit': _optionToJson(unit),
    'lead': _optionToJson(lead),
    'iso_version_id': isoVersionId,
    'planned_start': plannedStart.toIso8601String(),
    'planned_end': plannedEnd.toIso8601String(),
    'schedule_start': scheduleStart.toIso8601String(),
    'schedule_end': scheduleEnd.toIso8601String(),
    'finding_due_date': findingDueDate?.toIso8601String(),
    'auditors': [for (final auditor in auditors) auditor.toJson()],
    'scopes': [for (final scope in scopes) scope.toJson()],
    if (savedAt != null) 'saved_at': savedAt!.toUtc().toIso8601String(),
  };
}

class AuditPlanDraftStore {
  AuditPlanDraftStore(this._store);

  static const relativePath = 'drafts/audit-plan.json';
  final LocalStore _store;

  Future<void> save(AuditPlanDraftSnapshot snapshot) async {
    try {
      await _store.writeJson(relativePath, {
        ...snapshot.toJson(),
        'saved_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<AuditPlanDraftSnapshot?> load() async {
    try {
      final json = await _store.readJson(relativePath);
      if (json == null) {
        return null;
      }
      return AuditPlanDraftSnapshot.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    try {
      await _store.delete(relativePath);
    } catch (_) {}
  }
}

Map<String, dynamic>? _optionToJson(LookupOption? option) {
  if (option == null) {
    return null;
  }
  return {
    'id': option.id,
    'label': option.label,
    'subtitle': option.subtitle,
    'raw': option.raw,
  };
}

LookupOption? _optionFromJson(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is! Map) {
    throw const FormatException('Invalid lookup option');
  }
  final map = Map<String, dynamic>.from(value);
  final raw = map['raw'];
  return LookupOption(
    id: _requiredString(map, 'id'),
    label: _requiredString(map, 'label'),
    subtitle: _optionalString(map, 'subtitle'),
    raw: raw is Map ? Map<String, dynamic>.from(raw) : const {},
  );
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Invalid $key');
  }
  return value;
}

String? _optionalString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw FormatException('Invalid $key');
  }
  return value;
}

bool _requiredBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! bool) {
    throw FormatException('Invalid $key');
  }
  return value;
}

DateTime _requiredDate(Object? value) {
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) {
    throw const FormatException('Invalid date');
  }
  return parsed;
}

DateTime? _optionalDate(Object? value) {
  if (value == null) {
    return null;
  }
  return _requiredDate(value);
}
