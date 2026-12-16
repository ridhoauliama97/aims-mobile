import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/data/models/capa_detail.dart';
import 'package:aims_mobile/data/models/capa_summary.dart';
import 'package:aims_mobile/data/models/checklist_template.dart';
import 'package:aims_mobile/data/models/five_s_assessment.dart';
import 'package:aims_mobile/data/models/five_s_item.dart';
import 'package:aims_mobile/data/models/finding.dart';
import 'package:aims_mobile/data/models/finding_detail.dart';
import 'package:aims_mobile/data/models/workflow_action.dart';
import 'package:aims_mobile/data/models/five_s_schedule.dart';
import 'package:aims_mobile/data/models/p3_assessment.dart';
import 'package:aims_mobile/data/models/p3_item.dart';
import 'package:aims_mobile/data/models/home_dashboard.dart';
import 'package:aims_mobile/data/models/mobile_module.dart';
import 'package:aims_mobile/data/models/p3_schedule.dart';
import 'package:aims_mobile/data/models/report_center.dart';
import 'package:aims_mobile/data/models/branding.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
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
  permissions: const ['audit_plans:read', 'corrective_actions:update'],
  scopeKind: 'organization',
);

UserProfile profileWith({
  String id = 'user-1',
  List<String> roles = const ['AUDITOR'],
  List<String> permissions = const ['audit_plans:read'],
}) => UserProfile(
  id: id,
  username: '1234',
  fullname: 'Demo User',
  email: null,
  phone: null,
  division: null,
  company: null,
  avatarUrl: null,
  signatureUrl: null,
  roles: roles,
  permissions: permissions,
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

final systemAdminProfileFixture = UserProfile(
  id: 'admin-1',
  username: 'admin',
  fullname: 'System Administrator',
  email: null,
  phone: null,
  division: null,
  company: null,
  avatarUrl: null,
  signatureUrl: null,
  roles: const ['SYSTEM_ADMIN'],
  permissions: const [],
  scopeKind: 'all',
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

AuditExecution executionFixture({
  AuditFindingRef? finding,
  String status = 'in_progress',
}) => AuditExecution(
  id: 'e1',
  executionNo: 'AE-2026-0001',
  status: status,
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
    'planned' => [
      const WorkflowAction(
        actionCode: 'schedule',
        name: 'Jadwalkan',
        toStateCode: 'scheduled',
        requiresComment: false,
        requiresEvidence: false,
      ),
    ],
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
    'score_calculation' => [
      const WorkflowAction(
        actionCode: 'complete',
        name: 'Selesaikan Penilaian',
        toStateCode: 'completed',
        requiresComment: false,
        requiresEvidence: false,
      ),
    ],
    'completed' => [
      const WorkflowAction(
        actionCode: 'evaluate_gaps',
        name: 'Evaluasi Gap',
        toStateCode: 'gap_evaluated',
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

P3ScheduleSummary p3ScheduleSummaryFixture({
  String id = 's1',
  String status = 'scheduled',
}) => P3ScheduleSummary(
  id: id,
  title: 'P3 Kepala Shift',
      status: status,
      leaderEmployeeId: 'emp-leader',
      assessorUserId: 'user-1',
      scheduledStart: DateTime.utc(2026, 12, 12, 1),
      organizationUnitId: 'u1',
      templateVersionId: 'v1',
    );

P3ScheduleDetail p3ScheduleDetailFixture({
  String status = 'scheduled',
  String? assessmentId,
  List<WorkflowAction>? actions,
}) {
  final resolvedActions =
      actions ??
      (status == 'scheduled'
          ? const [
              WorkflowAction(
                actionCode: 'start',
                name: 'Mulai',
                toStateCode: 'in_progress',
                requiresComment: false,
                requiresEvidence: false,
              ),
            ]
          : const <WorkflowAction>[]);
  return P3ScheduleDetail(
    summary: p3ScheduleSummaryFixture(status: status),
    assessment: assessmentId == null
        ? null
        : P3ScheduleAssessmentRef(
            id: assessmentId,
            assessmentNo: 'P3A-1',
            status: status == 'scheduled' ? 'in_progress' : status,
            totalScore: null,
          ),
    actions: resolvedActions,
    assessmentObjective: 'Tujuan assessment',
    successCriteria: 'Kriteria keberhasilan',
    evidenceExpectation: 'Ekspektasi bukti',
    riskContext: 'Konteks risiko',
  );
}

P3Item p3ItemFixture({
  String id = 'i1',
  double? score,
  String? remarks,
  String? conformity,
  String? applicability,
  String? evidenceSummary,
  int evidenceCount = 0,
  bool evidenceRequired = false,
}) => P3Item(
  id: id,
  domainId: 'd1',
  criterion: P3Criterion(
    criterionNo: '1',
    description: 'Kriteria 1 Pengajaran',
    maxScore: 5,
    weight: null,
    isRequired: true,
    evidenceRequired: evidenceRequired,
    acceptanceCriteria: 'Ada bukti',
    evidenceGuidance: 'Foto sesi',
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

P3Assessment p3AssessmentFixture({
  String status = 'in_progress',
  int itemCount = 2,
  bool complete = false,
}) => P3Assessment(
  id: 'a1',
  assessmentNo: 'P3A-1',
  status: status,
  totalScore: complete ? 80 : null,
  scheduleId: 's1',
  leaderEmployeeId: 'emp-leader',
  templateVersionId: 'v1',
  assessedAt: DateTime.utc(2026, 12, 12),
  submittedAt: complete ? DateTime.utc(2026, 12, 12) : null,
  assessmentObjective: 'Menilai pengajaran',
  successCriteria: 'Standar diterapkan',
  evidenceExpectation: 'Foto sesi',
  riskContext: 'Lini produksi',
  domains: const [
    P3Domain(
      id: 'd1',
      code: 'PENGAJARAN',
      name: 'Pengajaran',
      sequenceNo: 1,
    ),
    P3Domain(
      id: 'd2',
      code: 'PENGAWASAN',
      name: 'Pengawasan',
      sequenceNo: 2,
    ),
    P3Domain(
      id: 'd3',
      code: 'PENGONTROLAN',
      name: 'Pengontrolan',
      sequenceNo: 3,
    ),
  ],
  scores: complete
      ? const [P3DomainScore(domainId: 'd1', score: 80)]
      : const [],
  items: List.generate(
    itemCount,
    (index) => p3ItemFixture(
      id: 'i${index + 1}',
      score: complete ? 4 : null,
      remarks: complete ? 'OK' : null,
      conformity: complete ? 'conforming' : null,
      evidenceSummary: complete ? 'Bukti' : null,
    ),
  ),
);

Finding findingFixture({
  String id = 'f1',
  String status = 'assigned',
  String findingNo = 'FND-2026-0001',
  String title = 'Log shift belum lengkap',
}) => Finding(
  id: id,
  findingNo: findingNo,
  status: status,
  title: title,
  dueDate: DateTime.utc(2026, 12, 20),
  sourceModule: 'audit',
);

FindingDetail findingDetailFixture({
  Finding? summary,
  String description = 'Catatan shift belum diisi lengkap.',
  String status = 'assigned',
  List<WorkflowAction> actions = const [],
}) => FindingDetail(
  summary: summary ?? findingFixture(status: status),
  actions: actions,
  description: description,
  conditionFound: 'Log shift kosong.',
  criteria: 'Standar shift 8.1',
  causeSummary: 'Petugas belum mengisi log.',
  impact: 'Jejak proses tidak lengkap.',
  recommendation: 'Isi log sebelum akhir shift.',
);

CapaSummary capaSummaryFixture({
  String id = 'c1',
  String status = 'open',
  String title = 'Melengkapi log pembuangan limbah B3',
  String? sourceModule,
  String? findingStatus,
  String? auditPlanNo,
  String? auditPlanStatus,
}) => CapaSummary(
  id: id,
  actionNo: 'CAPA-2026-0001',
  findingId: 'f1',
  title: title,
      description: 'Uraian tindakan',
      status: status,
      actionType: 'corrective',
      plannedStart: null,
      dueDate: DateTime.utc(2026, 12, 20),
      completedAt: null,
      effectivenessReviewRequired: false,
      sourceModule: sourceModule,
      findingStatus: findingStatus,
      auditPlanNo: auditPlanNo,
      auditPlanStatus: auditPlanStatus,
    );

CapaRootCause capaRootCauseFixture({bool isPrimary = true}) => CapaRootCause(
  id: 'r1',
  method: '5 Why',
  causeDescription: 'Tidak ada PIC pencatatan',
  isPrimary: isPrimary,
  sequenceNo: null,
);

ReportEndpoint reportEndpointFixture({String id = 'e1'}) => ReportEndpoint(
  id: id,
  name: 'aims',
  systemCode: 'aims',
  mode: 'async_job',
  baseUrl: 'http://192.168.10.100:5007/reports',
);

ReportCatalogItem reportCatalogItemFixture({
  String endpointId = 'e1',
  String type = 'audit-closure',
  String title = 'Audit Closure',
  String category = 'Internal Audit',
  List<ReportParam> params = const [],
}) => ReportCatalogItem(
  endpointId: endpointId,
  type: type,
  title: title,
  category: category,
  params: params,
);

ReportJob reportJobFixture({
  String status = 'completed',
  int progress = 100,
  String? fileName = 'report.pdf',
  int sizeBytes = 2600,
}) => ReportJob(
  id: 'j1',
  type: 'audit-closure',
  status: status,
  progress: progress,
  fileName: status == 'completed' ? fileName : null,
  sizeBytes: status == 'completed' ? sizeBytes : null,
);

CapaDetail capaDetailFixture({
  String status = 'open',
  bool withRootCause = false,
  bool withDueDate = true,
  bool effectivenessReviewRequired = false,
  List<CapaVerification> verifications = const [],
  List<CapaEffectivenessReview> effectivenessReviews = const [],
  List<WorkflowAction>? actions,
}) => CapaDetail(
  id: 'c1',
  actionNo: 'CAPA-2026-0001',
  findingId: 'f1',
  title: 'Melengkapi log pembuangan limbah B3',
  description: 'Uraian tindakan',
  status: status,
  actionType: 'corrective',
  plannedStart: null,
  dueDate: withDueDate ? DateTime.utc(2026, 12, 20) : null,
  completedAt: null,
  effectivenessReviewRequired: effectivenessReviewRequired,
  finding: const CapaFindingRef(
    id: 'f1',
    findingNo: 'FND-1',
    title: 'Log B3 belum lengkap',
    status: 'assigned',
  ),
  assignment: const CapaAssignment(
    assigneeUserId: 'user-1',
    assigneeEmployeeId: null,
  ),
  rootCauses: withRootCause ? [capaRootCauseFixture()] : const [],
  verifications: verifications,
  effectivenessReviews: effectivenessReviews,
  dueDateHistory: const [],
  actions:
      actions ??
      switch (status) {
        'open' => const [
          WorkflowAction(
            actionCode: 'analyze',
            name: 'Analyze',
            toStateCode: 'root_cause_analysis',
            requiresComment: false,
            requiresEvidence: false,
          ),
        ],
        'root_cause_analysis' => const [
          WorkflowAction(
            actionCode: 'plan',
            name: 'Plan',
            toStateCode: 'action_planned',
            requiresComment: false,
            requiresEvidence: false,
          ),
        ],
        'action_planned' => const [
          WorkflowAction(
            actionCode: 'implement',
            name: 'Implement',
            toStateCode: 'implementation',
            requiresComment: false,
            requiresEvidence: false,
          ),
        ],
        'implementation' => const [
          WorkflowAction(
            actionCode: 'submit',
            name: 'Submit',
            toStateCode: 'submitted_for_verification',
            requiresComment: false,
            requiresEvidence: true,
          ),
        ],
        'submitted_for_verification' => const [
          WorkflowAction(
            actionCode: 'begin_verification',
            name: 'Mulai Verifikasi',
            toStateCode: 'verification',
            requiresComment: false,
            requiresEvidence: false,
          ),
        ],
        'verification' => const [
          WorkflowAction(
            actionCode: 'close',
            name: 'Tutup CAPA',
            toStateCode: 'closed',
            requiresComment: false,
            requiresEvidence: false,
          ),
          WorkflowAction(
            actionCode: 'reject',
            name: 'Tolak',
            toStateCode: 'rejected',
            requiresComment: true,
            requiresEvidence: false,
          ),
        ],
        _ => const [],
      },
);

HomeTask homeTaskFixture({
  MobileModule module = MobileModule.audit,
  String id = 't1',
  String code = 'T-1',
  String title = 'Tugas',
  String status = 'completed',
  DateTime? updatedAt,
}) => HomeTask(
  module: module,
  id: id,
  code: code,
  title: title,
  status: status,
  updatedAt: updatedAt,
);

HomeModuleSnapshot homeSnapshotFixture({
  MobileModule module = MobileModule.audit,
  List<HomeTask> tasks = const [],
  AppFailure? error,
}) => HomeModuleSnapshot(module: module, tasks: tasks, error: error);
