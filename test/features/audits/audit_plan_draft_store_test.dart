import 'dart:io';

import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/models/lookup_option.dart';
import 'package:aims_mobile/features/audits/audit_plan_draft_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saves, loads and clears a draft per store', () async {
    final dir = Directory.systemTemp.createTempSync('aims-draft-store');
    addTearDown(() => dir.delete(recursive: true));
    final store = AuditPlanDraftStore(LocalStore(dir));
    await store.save(AuditPlanDraftSnapshot(
      step: 2,
      title: 'Draft audit',
      objective: 'Tujuan',
      auditType: 'internal',
      riskBasis: 'Risiko',
      processImportance: 'Penting',
      previousResults: 'Sebelumnya',
      scopeBasis: 'Scope',
      changesAffectingQms: 'Perubahan',
      auditCriteria: 'Kriteria',
      location: 'Ruang',
      findingTitle: '',
      findingDescription: '',
      programme: const LookupOption(id: 'prg-1', label: 'Programme', raw: {'qms_profile_id': 'qms-1'}),
      unit: null,
      lead: null,
      isoVersionId: 'iso-1',
      plannedStart: DateTime(2026, 12, 16),
      plannedEnd: DateTime(2026, 12, 20),
      scheduleStart: DateTime(2026, 12, 16, 8),
      scheduleEnd: DateTime(2026, 12, 16, 12),
      findingDueDate: null,
      auditors: const [],
      scopes: const [],
    ));
    final loaded = await store.load();
    expect(loaded?.title, 'Draft audit');
    expect(loaded?.step, 2);
    expect(loaded?.programme?.raw['qms_profile_id'], 'qms-1');
    await store.clear();
    expect(await store.load(), isNull);
  });

  test('returns null for unknown version or malformed JSON', () async {
    final dir = Directory.systemTemp.createTempSync('aims-draft-version');
    addTearDown(() => dir.delete(recursive: true));
    final local = LocalStore(dir);
    final store = AuditPlanDraftStore(local);
    await local.writeJson(AuditPlanDraftStore.relativePath, {'version': 99});
    expect(await store.load(), isNull);
    await local.writeJson(AuditPlanDraftStore.relativePath, {'version': 1, 'step': 'x'});
    expect(await store.load(), isNull);
  });
}
