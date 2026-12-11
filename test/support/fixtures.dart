import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/data/models/checklist_template.dart';
import 'package:aims_mobile/data/models/five_s_assessment.dart';
import 'package:aims_mobile/data/models/five_s_item.dart';
import 'package:aims_mobile/data/models/five_s_schedule.dart';
import 'package:aims_mobile/data/models/workflow_action.dart';
import 'package:aims_mobile/data/models/branding.dart';
import 'package:aims_mobile/data/models/user_profile.dart';

final profileFixture = UserProfile(
  id: 'user-1',
  username: '1234',
  fullname: 'Auditor Satu',
  email: null,
  phone: null,
  division: null,
  company: null,
  avatarUrl: null,
  signatureUrl: null,
  roles: const ['AUDITOR'],
  permissions: const ['audit_plans:read'],
  scopeKind: 'organization',
);

final secondProfileFixture = UserProfile(
  id: 'user-2',
  username: '5678',
  fullname: 'Auditor Dua',
  email: null,
  phone: null,
  division: null,
  company: null,
  avatarUrl: null,
  signatureUrl: null,
  roles: const ['AUDITOR'],
  permissions: const ['audit_plans:read'],
  scopeKind: 'organization',
);

const brandingFixture = Branding(
  appName: 'AIMS',
  appSubtitle: 'Audit & Improvement Management System',
  appDescription: '',
  logoUrl: null,
);

AuditPlanSummary planFixture(String id, {String status = 'planned'}) => AuditPlanSummary(
  id: id,
  planNo: 'AP-$id',
  title: 'Audit $id',
  status: status,
  plannedStart: null,
  plannedEnd: null,
  organizationUnitId: null,
  leadAuditorUserId: null,
);

AuditPlanDetail detailFixture({
  String status = 'scheduled',
  bool withExecution = false,
  List<String> actions = const ['start'],
}) => AuditPlanDetail(
  summary: AuditPlanSummary(
    id: 'p1',
    planNo: 'AP-2026-0001',
    title: 'Audit QA',
    status: status,
    plannedStart: null,
    plannedEnd: null,
    organizationUnitId: 'u1',
    leadAuditorUserId: 'user-1',
  ),
  objective: 'Memastikan proses sesuai standar.',
  auditType: 'internal',
  execution: withExecution
      ? const AuditExecutionRef(id: 'e1', executionNo: 'AE-1', status: 'in_progress')
      : null,
  actions: actions
      .map(
        (code) => WorkflowAction(
          actionCode: code,
          name: code,
          toStateCode: 'x',
          requiresComment: false,
          requiresEvidence: false,
        ),
      )
      .toList(),
  auditors: const [PlanAuditor(userId: 'user-1', isLead: true)],
  schedules: const [],
  scopes: const [],
  findings: const [],
);

ChecklistTemplate templateFixture(String id, {String? versionId = 'v1'}) =>
    ChecklistTemplate(id: id, code: 'C-$id', name: 'Checklist $id', currentVersionId: versionId);

AuditExecution executionFixture({AuditFindingRef? finding}) => AuditExecution(
  id: 'e1',
  executionNo: 'AE-2026-0001',
  status: 'in_progress',
  plan: const AuditExecutionPlanRef(
    id: 'p1',
    planNo: 'AP-2026-0001',
    title: 'Audit QA',
    status: 'in_progress',
  ),
  items: [
    AuditExecutionItem(
      id: 'i1',
      itemNo: '1.1',
      sectionTitle: 'Kepemimpinan',
      questionText: 'Apakah pemimpin menetapkan sasaran?',
      guidance: null,
      response: AuditResponse(
        id: 'r1',
        response: finding == null ? 'comply' : 'non_comply',
        remarks: 'Baik',
        respondedAt: '2026-12-01T00:00:00.000Z',
      ),
      evidenceCount: 0,
      finding: finding,
    ),
    const AuditExecutionItem(
      id: 'i2',
      itemNo: '2.1',
      sectionTitle: 'Operasi',
      questionText: 'Apakah proses berjalan?',
      guidance: 'Periksa rekaman.',
      response: null,
      evidenceCount: 2,
      finding: null,
    ),
  ],
);

FiveSItem fiveSItemFixture({
  String id = 'i1',
  double? score,
  String? remarks,
  String? conformity,
  String? applicability,
  String? evidenceSummary,
  int evidenceCount = 0,
  bool evidenceRequired = false,
}) {
  return FiveSItem(
    id: id,
    domainId: 'd1',
    criterion: FiveSCriterion(
      criterionNo: '1',
      description: 'Barang tidak perlu',
      maxScore: 4,
      weight: 4,
      isRequired: true,
      evidenceRequired: evidenceRequired,
      acceptanceCriteria: 'Tidak ada barang',
      evidenceGuidance: 'Foto area',
    ),
    score: score,
    isGap: false,
    remarks: remarks,
    conformityResult: conformity,
    applicabilityJustification: applicability,
    objectiveEvidenceSummary: evidenceSummary,
    evidenceCount: evidenceCount,
    finding: null,
  );
}

FiveSAssessment fiveSAssessmentFixture({
  String status = 'in_progress',
  int itemCount = 2,
  bool complete = false,
}) {
  final items = List<FiveSItem>.generate(
    itemCount,
    (index) => fiveSItemFixture(
      id: 'i${index + 1}',
      score: complete ? 3 : null,
      remarks: complete ? 'OK' : null,
      conformity: complete ? 'conforming' : null,
      evidenceSummary: complete ? 'Bukti' : null,
      evidenceCount: complete ? 1 : 0,
    ),
    growable: false,
  );
  return FiveSAssessment(
    id: 'ae1',
    assessmentNo: 'AE-1',
    status: status,
    totalScore: complete ? 80 : null,
    fiveSScheduleId: 's1',
    completedAt: null,
    patrol: const FiveSPatrolRef(patrolNo: 'PT-1', patrolledAt: null),
    domains: const [
      FiveSDomain(id: 'd1', code: 'SORT', name: 'Sort', sequenceNo: 1),
    ],
    scores: const [],
    items: items,
    assessmentObjective: 'Tujuan assessment',
    successCriteria: 'Kriteria keberhasilan',
    evidenceExpectation: 'Ekspektasi bukti',
    riskContext: 'Konteks risiko',
  );
}

FiveSScheduleSummary fiveSScheduleSummaryFixture({
  String id = 's1',
  String status = 'scheduled',
}) {
  return FiveSScheduleSummary(
    id: id,
    title: 'Patroli 5S',
    status: status,
    scheduledStart: DateTime.utc(2026, 12, 12),
    fiveSAreaId: 'a1',
    organizationUnitId: 'u1',
    assessorUserId: 'user-1',
  );
}

FiveSScheduleDetail fiveSScheduleFixture({
  String status = 'scheduled',
  String? assessmentId,
}) {
  final actions = switch (status) {
    'scheduled' => [
      const WorkflowAction(
        actionCode: 'start',
        name: 'Mulai Patroli',
        toStateCode: 'in_progress',
        requiresComment: false,
        requiresEvidence: false,
      ),
    ],
    'in_progress' => [
      const WorkflowAction(
        actionCode: 'assess',
        name: 'Mulai Penilaian Lima Domain',
        toStateCode: 'assessment',
        requiresComment: false,
        requiresEvidence: false,
      ),
    ],
    'assessment' => [
      const WorkflowAction(
        actionCode: 'calculate',
        name: 'Hitung Skor',
        toStateCode: 'score_calculation',
        requiresComment: false,
        requiresEvidence: false,
      ),
    ],
    _ => const <WorkflowAction>[],
  };
  return FiveSScheduleDetail(
    summary: fiveSScheduleSummaryFixture(status: status),
    area: const FiveSAreaRef(id: 'a1', areaId: 'area-1'),
    patrol: status == 'scheduled'
        ? null
        : const FiveSPatrolRef(patrolNo: 'PT-1', patrolledAt: null),
    assessment: assessmentId == null
        ? null
        : FiveSScheduleAssessmentRef(
            id: assessmentId,
            assessmentNo: 'AE-1',
            status: status == 'scheduled' ? 'in_progress' : status,
            totalScore: null,
          ),
    actions: actions,
    assessmentObjective: 'Tujuan assessment',
    successCriteria: 'Kriteria keberhasilan',
    evidenceExpectation: 'Ekspektasi bukti',
    riskContext: 'Konteks risiko',
  );
}
