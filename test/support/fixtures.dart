import 'package:aims_mobile/data/models/audit_execution.dart';
import 'package:aims_mobile/data/models/audit_plan.dart';
import 'package:aims_mobile/data/models/checklist_template.dart';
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
