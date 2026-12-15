import { writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

export const demoScopes = [
  { code: 'DEMO-AUDIT-IA', name: 'Demo - Internal Audit', unitName: 'Internal Audit' },
  { code: 'DEMO-AUDIT-PROD', name: 'Demo - Produksi Inject (Audit)', unitName: 'Produksi Inject' },
  { code: 'DEMO-5S-AREA-A', name: 'Demo - Area Produksi A', unitName: 'Area Produksi A' },
  { code: 'DEMO-P3-PROD', name: 'Demo - Produksi Inject (P3)', unitName: 'Produksi Inject' },
  { code: 'DEMO-QA', name: 'Demo - QA', unitName: 'QA' },
];

export const demoUsers = [
  {
    displayName: 'Demo User - Kepala Departemen Audit Internal',
    username: 'demo.audit.head',
    employeeNumber: 'DEMO-AUD-HEAD',
    unitName: 'Internal Audit',
    roleCode: 'AUDIT_MANAGER',
    scopeCodes: ['DEMO-AUDIT-IA', 'DEMO-AUDIT-PROD'],
  },
  {
    displayName: 'Demo User - Anggota Audit Internal',
    username: 'demo.audit.member',
    employeeNumber: 'DEMO-AUD-MEMBER',
    unitName: 'Internal Audit',
    roleCode: 'AUDITOR',
    scopeCodes: ['DEMO-AUDIT-IA', 'DEMO-AUDIT-PROD'],
  },
  {
    displayName: 'Demo User - Manager Audit Internal',
    username: 'demo.audit.manager',
    employeeNumber: 'DEMO-AUD-MANAGER',
    unitName: 'Internal Audit',
    roleCode: 'AUDIT_MANAGER',
    scopeCodes: ['DEMO-AUDIT-IA', 'DEMO-AUDIT-PROD'],
  },
  {
    displayName: 'Demo User - Koordinator 5S',
    username: 'demo.5s.coordinator',
    employeeNumber: 'DEMO-5S-COORD',
    unitName: 'Area Produksi A',
    roleCode: 'FIVE_S_COORDINATOR',
    scopeCodes: ['DEMO-5S-AREA-A'],
  },
  {
    displayName: 'Demo User - Assessor 5S',
    username: 'demo.5s.assessor',
    employeeNumber: 'DEMO-5S-ASSESSOR',
    unitName: 'Area Produksi A',
    roleCode: 'FIVE_S_ASSESSOR',
    scopeCodes: ['DEMO-5S-AREA-A'],
  },
  {
    displayName: 'Demo User - Koordinator P3',
    username: 'demo.p3.coordinator',
    employeeNumber: 'DEMO-P3-COORD',
    unitName: 'Produksi Inject',
    roleCode: 'P3_COORDINATOR',
    scopeCodes: ['DEMO-P3-PROD'],
  },
  {
    displayName: 'Demo User - Assessor P3',
    username: 'demo.p3.assessor',
    employeeNumber: 'DEMO-P3-ASSESSOR',
    unitName: 'Produksi Inject',
    roleCode: 'P3_ASSESSOR',
    scopeCodes: ['DEMO-P3-PROD'],
  },
  {
    displayName: 'Demo User - Verifikator P3',
    username: 'demo.p3.verifier',
    employeeNumber: 'DEMO-P3-VERIFIER',
    unitName: 'QA',
    roleCode: 'P3_VERIFIER',
    scopeCodes: ['DEMO-P3-PROD', 'DEMO-QA'],
  },
  {
    displayName: 'Demo User - Pemimpin Shift Produksi',
    username: 'demo.p3.leader',
    employeeNumber: 'DEMO-P3-LEADER',
    unitName: 'Produksi Inject',
    roleCode: 'P3_LEADER',
    scopeCodes: ['DEMO-P3-PROD'],
  },
  {
    displayName: 'Demo User - Pemilik Temuan',
    username: 'demo.capa.owner',
    employeeNumber: 'DEMO-CAPA-OWNER',
    unitName: 'Produksi Inject',
    roleCode: 'FINDING_OWNER',
    scopeCodes: ['DEMO-P3-PROD'],
  },
  {
    displayName: 'Demo User - Verifikator CAPA',
    username: 'demo.capa.verifier',
    employeeNumber: 'DEMO-CAPA-VERIFIER',
    unitName: 'QA',
    roleCode: 'CAPA_VERIFIER',
    scopeCodes: ['DEMO-P3-PROD', 'DEMO-QA'],
  },
];

export function masterDataPlan() {
  return [
    { kind: 'iso-standard', code: 'ISO 9001', label: 'ISO 9001 (Demo)' },
    { kind: 'iso-standard-version', code: '2026', label: 'ISO 9001:2026 (Demo)' },
    { kind: 'qms-profile', code: 'DEMO-QMS-ISO9001', label: 'QMS ISO 9001 (Demo)' },
    { kind: 'qms-retention-class', code: 'DEMO-AUDIT-7Y', label: 'Audit records 7 years' },
    { kind: 'audit-question-bank', code: 'DEMO-QB-ISO9001', label: 'Bank pertanyaan ISO 9001' },
    { kind: 'audit-checklist-template', code: 'DEMO-CHK-ISO9001', label: 'Checklist Audit ISO 9001' },
    { kind: 'audit-checklist-section', code: '1', label: 'Konteks dan kepemimpinan' },
    { kind: 'audit-checklist-item', code: '1.1', label: 'Pertanyaan audit demo' },
    { kind: 'audit-programme', code: 'DEMO-PRG-IA-2026', label: 'Program Audit Internal 2026' },
    { kind: 'qms-operational-control', code: 'DEMO-OPC-P3', label: 'Kontrol operasional P3' },
    { kind: 'qms-operational-control', code: 'DEMO-OPC-5S', label: 'Kontrol operasional 5S' },
    { kind: 'leader-standard-work', code: 'DEMO-LSW-P3', label: 'Pemimpin Shift Produksi' },
    { kind: 'five-s-area', code: 'AREA-5S-UJI', label: 'Area Produksi A (QMS defaults)' },
  ];
}

export function demoRecordPlan() {
  return [
    {
      module: 'audit',
      title: 'DEMO - Audit Internal Produksi Q4 2026',
      detail: 'Plan + scope + two auditors + schedule + start',
      transitions: ['plan', 'schedule', 'start'],
      evidence: false,
    },
    {
      module: 'five-s',
      title: 'DEMO - Patroli 5S Produksi A',
      detail: 'Schedule on Area Produksi A',
      transitions: ['schedule'],
      evidence: false,
    },
    {
      module: 'p3',
      title: 'DEMO - P3 Pemimpin Shift Produksi',
      detail: 'Schedule from DEMO-LSW-P3',
      transitions: ['schedule'],
      evidence: false,
    },
    {
      module: 'capa',
      title: 'DEMO - CAPA Produksi',
      findingTitle: 'DEMO - Temuan CAPA Produksi',
      auditFindingTitle: 'DEMO - Temuan Audit Produksi',
      detail:
        'Manual finding/CAPA plus an audit-linked finding and open CAPA',
      transitions: ['analyze', 'plan', 'implement', 'submit'],
      evidence: true,
    },
  ];
}

export function labelFor(row) {
  const left = row?.code ?? row?.title ?? row?.control_no ?? row?.version_label;
  const right = row?.name ?? row?.title;
  return [left, right].filter(Boolean).join(' — ');
}

let cookie = '';
let baseUrl = '';
let adminUsername = '';
let adminPassword = '';
let demoPassword = '';
let dryRun = false;
const resolved = { users: {}, scopes: {}, master: {} };

function log(message) {
  console.log(message);
}

async function api(method, path, body) {
  const response = await fetch(`${baseUrl}${path}`, {
    method,
    headers: {
      accept: 'application/json',
      ...(body === undefined ? {} : { 'content-type': 'application/json' }),
      ...(cookie ? { cookie } : {}),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const setCookie = response.headers.get('set-cookie');
  if (setCookie) {
    cookie = setCookie.split(';')[0];
  }
  if (!response.ok) {
    const text = await response.text();
    const error = new Error(`${method} ${path} -> ${response.status}: ${text}`);
    error.status = response.status;
    error.body = text;
    throw error;
  }
  if (response.status === 204) {
    return null;
  }
  return response.json();
}

async function list(path, query = {}) {
  const params = new URLSearchParams({
    page: '1',
    page_size: '100',
    ...query,
  });
  const data = await api('GET', `${path}?${params.toString()}`);
  return data?.items ?? [];
}

export async function login() {
  await api('POST', '/auth/login', {
    username: adminUsername,
    password: adminPassword,
  });
  if (!cookie) {
    throw new Error('Login did not return an aims_session cookie');
  }
}

async function findUnit(name) {
  const rows = await list('/organization-units', { q: name, page_size: '50' });
  const row = rows.find((candidate) => candidate.name === name);
  if (!row) {
    throw new Error(`Organization unit "${name}" was not found`);
  }
  return row;
}

async function findRole(code) {
  const rows = await list('/roles', { q: code, page_size: '50' });
  const row = rows.find((candidate) => candidate.code === code);
  if (!row) {
    throw new Error(`Role "${code}" was not found`);
  }
  return row;
}

async function ensureRecord(path, field, value, payload) {
  const rows = await list(path, { q: value, page_size: '50' });
  const found = rows.find((row) => row[field] === value);
  if (found) {
    return found;
  }
  const created = await api('POST', path, payload);
  log(`+ ${path} ${value}`);
  return created;
}

export async function ensureEmployee(unitId, spec) {
  const rows = await list('/employees', { q: spec.employeeNumber, page_size: '50' });
  const found = rows.find((row) => row.employee_number === spec.employeeNumber);
  if (found) {
    return found;
  }
  const created = await api('POST', '/employees', {
    employee_number: spec.employeeNumber,
    full_name: spec.displayName,
    organization_unit_id: unitId,
    employment_status: 'active',
    is_active: true,
  });
  log(`+ employee ${spec.employeeNumber}`);
  return created;
}

export async function ensureUser(spec, employeeId) {
  const rows = await list('/users', { q: spec.username, page_size: '50' });
  const found = rows.find((row) => row.username === spec.username);
  if (found) {
    await api('PATCH', `/users/${found.id}`, {
      display_name: spec.displayName,
      status: 'active',
    });
    if (!found.employee) {
      throw new Error(
        `User ${spec.username} exists without an employee link; fix it in the web admin before seeding`,
      );
    }
    return found;
  }
  const created = await api('POST', '/users', {
    username: spec.username,
    display_name: spec.displayName,
    password: demoPassword,
    status: 'active',
    employee_id: employeeId,
  });
  log(`+ user ${spec.username}`);
  return created;
}

export async function ensureScope(scope, unitId) {
  const rows = await list('/access-scopes', { q: scope.code, page_size: '50' });
  const found = rows.find((row) => row.code === scope.code);
  if (found) {
    return found;
  }
  const created = await api('POST', '/access-scopes', {
    code: scope.code,
    name: scope.name,
    scope_type: 'organization',
    organization_unit_id: unitId,
    include_descendants: false,
    description: `Demo access scope for ${scope.unitName}`,
    is_active: true,
  });
  log(`+ access scope ${scope.code}`);
  return created;
}

export async function ensureUserRole(userId, roleId) {
  const rows = await list('/user-roles', { user_id: userId, page_size: '100' });
  if (rows.some((row) => row.role_id === roleId)) {
    return;
  }
  await api('POST', '/user-roles', { user_id: userId, role_id: roleId });
  log(`+ user role ${userId}`);
}

export async function ensureUserScope(userId, accessScopeId) {
  const rows = await list('/user-access-scopes', {
    user_id: userId,
    page_size: '100',
  });
  if (rows.some((row) => row.access_scope_id === accessScopeId)) {
    return;
  }
  await api('POST', '/user-access-scopes', {
    user_id: userId,
    access_scope_id: accessScopeId,
  });
  log(`+ user scope ${userId}`);
}

export async function ensureIso9001() {
  const standard = await ensureRecord(
    '/iso-standards',
    'code',
    'ISO 9001',
    {
      code: 'ISO 9001',
      name: 'ISO 9001 (Demo)',
      description: 'Company quality management baseline for the mobile demo.',
      issuing_body: 'ISO',
      is_active: true,
    },
  );
  const versions = await list('/iso-standard-versions', {
    iso_standard_id: standard.id,
    page_size: '100',
  });
  const version =
    versions.find((row) => row.version_label === '2026') ??
    (await api('POST', '/iso-standard-versions', {
      iso_standard_id: standard.id,
      version_label: '2026',
      published_year: 2026,
      effective_from: '2026-01-01',
      status: 'active',
    }));
  log(`= iso9001 standard ${standard.id} version ${version.id}`);
  return { standard, version };
}

export async function activateProfile(profileId) {
  try {
    await api('POST', `/qms-profiles/${profileId}/activate`);
    log(`+ activate qms profile ${profileId}`);
  } catch (error) {
    if (error.status === 404) {
      throw new Error(
        'POST /qms-profiles/:id/activate returned 404. Rebuild and reload the API with the QMS activation endpoint, then rerun the seed.',
      );
    }
    throw error;
  }
}

async function ensureQmsProfile(versionId) {
  const profile = await ensureRecord(
    '/qms-profiles',
    'code',
    'DEMO-QMS-ISO9001',
    {
      code: 'DEMO-QMS-ISO9001',
      name: 'QMS ISO 9001 (Demo)',
      description: 'Quality management profile for the mobile demo.',
      iso_standard_version_id: versionId,
      scope_statement: 'Seluruh proses produksi dan audit internal demo.',
      effective_from: '2026-01-01',
    },
  );
  if (profile.status !== 'active') {
    await activateProfile(profile.id);
  }
  return profile;
}

async function ensureRetentionClass() {
  return ensureRecord(
    '/qms-retention-classes',
    'code',
    'DEMO-AUDIT-7Y',
    {
      code: 'DEMO-AUDIT-7Y',
      name: 'Audit records 7 years',
      description: 'Demo retention class for audit records.',
      retention_months: 84,
      disposition_action: 'archive',
      legal_hold_allowed: true,
      is_active: true,
    },
  );
}

async function ensureQuestionBank(versionId) {
  return ensureRecord(
    '/audit-question-banks',
    'code',
    'DEMO-QB-ISO9001',
    {
      code: 'DEMO-QB-ISO9001',
      name: 'Bank pertanyaan ISO 9001',
      description: 'Demo question bank for ISO 9001 audits.',
      iso_standard_version_id: versionId,
      is_active: true,
    },
  );
}

async function ensureChecklist(bankId) {
  const rows = await list('/audit-checklist-templates', {
    q: 'DEMO-CHK-ISO9001',
    page_size: '50',
  });
  let template = rows.find((row) => row.code === 'DEMO-CHK-ISO9001');
  if (!template) {
    template = await api('POST', '/audit-checklist-templates', {
      code: 'DEMO-CHK-ISO9001',
      name: 'Checklist Audit ISO 9001',
      description: 'Demo checklist for the mobile audit flow.',
      audit_question_bank_id: bankId,
    });
    log('+ checklist template DEMO-CHK-ISO9001');
  }
  let detail = await api('GET', `/audit-checklist-templates/${template.id}`);
  if (detail.current_version_id) {
    return { template, versionId: detail.current_version_id };
  }
  const versions = detail.versions ?? [];
  let version = versions.find((row) => row.status === 'draft');
  if (!version) {
    version = await api('POST', `/audit-checklist-templates/${template.id}/versions`);
    log('+ checklist draft version');
  }
  detail = await api(
    'GET',
    `/audit-checklist-templates/${template.id}?version_id=${version.id}`,
  );
  const sections = detail.selected_version?.sections ?? [];
  let section = sections[0];
  if (!section) {
    section = await api('POST', '/audit-checklist-sections', {
      audit_checklist_template_version_id: version.id,
      section_no: '1',
      title: 'Konteks dan kepemimpinan',
      sequence_no: 1,
    });
    log('+ checklist section 1');
  }
  if ((section.items ?? []).length === 0) {
    await api('POST', '/audit-checklist-items', {
      audit_checklist_section_id: section.id,
      item_no: '1.1',
      question_text:
        'Apakah proses produksi memiliki bukti penerapan standar ISO 9001?',
      guidance: 'Periksa catatan proses, kompetensi, dan tindak lanjut temuan.',
      expected_evidence: 'Catatan proses dan bukti tindak lanjut.',
      sequence_no: 1,
      audit_question_bank_id: bankId,
      is_required: true,
    });
    log('+ checklist item 1.1');
  }
  await api('POST', `/audit-checklist-versions/${version.id}/publish`);
  log('+ publish checklist version');
  return { template, versionId: version.id };
}

async function ensureAuditProgramme({
  unitId,
  ownerEmployeeId,
  profileId,
  retentionClassId,
}) {
  const payload = {
    code: 'DEMO-PRG-IA-2026',
    name: 'Program Audit Internal 2026',
    description: 'Program audit internal demo untuk Produksi Inject.',
    period_start: '2026-01-01',
    period_end: '2026-12-31',
    status: 'active',
    organization_unit_id: unitId,
    owner_employee_id: ownerEmployeeId,
    qms_profile_id: profileId,
    retention_class_id: retentionClassId,
    programme_objectives:
      'Memastikan proses produksi memenuhi persyaratan ISO 9001.',
    audit_methods: 'Wawancara, observasi lapangan, dan pemeriksaan dokumen.',
    reporting_destination: 'Manajemen Produksi dan QA',
  };
  const programme = await ensureRecord(
    '/audit-programs',
    'code',
    'DEMO-PRG-IA-2026',
    payload,
  );
  if (
    programme.qms_profile_id !== profileId ||
    programme.retention_class_id !== retentionClassId ||
    !programme.programme_objectives?.trim() ||
    !programme.audit_methods?.trim() ||
    !programme.reporting_destination?.trim()
  ) {
    const updated = await api('PATCH', `/audit-programs/${programme.id}`, {
      qms_profile_id: profileId,
      retention_class_id: retentionClassId,
      programme_objectives: payload.programme_objectives,
      audit_methods: payload.audit_methods,
      reporting_destination: payload.reporting_destination,
    });
    log('~ completed audit programme DEMO-PRG-IA-2026');
    return updated;
  }
  return programme;
}

async function findProcess(unitId, fallbackCode) {
  const rows = await list('/business-processes', {
    organization_unit_id: unitId,
    page_size: '100',
  });
  const active = rows.find((row) => row.is_active !== false) ?? rows[0];
  if (active) {
    return active.id;
  }
  const positions = await list('/positions', {
    organization_unit_id: unitId,
    page_size: '50',
  });
  const position =
    positions[0] ?? (await list('/positions', { page_size: '50' }))[0];
  if (!position) {
    throw new Error('No position is available to own a demo business process');
  }
  const created = await api('POST', '/business-processes', {
    code: fallbackCode,
    name: `Proses Demo ${fallbackCode}`,
    description: 'Proses demo untuk konteks QMS.',
    owner_position_id: position.id,
    organization_unit_id: unitId,
    is_active: true,
  });
  log(`+ business process ${fallbackCode}`);
  return created.id;
}

async function ensureOperationalControl({
  code,
  name,
  unitId,
  ownerEmployeeId,
  profileId,
  processId,
  scope,
  criteria,
  resources,
  monitoring,
  exceptionPath,
}) {
  return ensureRecord(
    '/qms-operational-controls',
    'control_no',
    code,
    {
      qms_profile_id: profileId,
      control_no: code,
      name,
      business_process_id: processId,
      organization_unit_id: unitId,
      owner_employee_id: ownerEmployeeId,
      product_service_scope: scope,
      acceptance_criteria: criteria,
      required_resources: resources,
      monitoring_method: monitoring,
      exception_path: exceptionPath,
      is_active: true,
    },
  );
}

async function ensureLsw({
  unitId,
  employeeId,
  profileId,
  controlId,
  code,
}) {
  return ensureRecord(
    '/leader-standard-work',
    'code',
    code,
    {
      code,
      name: 'Pemimpin Shift Produksi (Demo)',
      description: 'Standar kerja pemimpin shift untuk demo mobile.',
      employee_id: employeeId,
      organization_unit_id: unitId,
      status: 'active',
      effective_from: '2026-01-01',
      is_active: true,
      teaching_topic: 'Standar kerja pemimpin shift produksi.',
      teaching_objective:
        'Memastikan pemimpin shift menjalankan standar proses produksi.',
      duration_minutes: 30,
      qms_profile_id: profileId,
      qms_operational_control_id: controlId,
      success_criteria: 'Seluruh item standar shift terpenuhi dan tercatat.',
      evidence_expectation: 'Checklist shift dan foto area produksi.',
    },
  );
}

async function ensureFiveSArea({
  ownerEmployeeId,
  profileId,
  controlId,
}) {
  const rows = await list('/five-s-areas', { page_size: '200' });
  const area =
    rows.find((row) => row.area_code === 'AREA-5S-UJI') ??
    rows.find((row) => row.area_name === 'Area Produksi A');
  if (!area) {
    throw new Error('5S area "Area Produksi A" (AREA-5S-UJI) was not found');
  }
  await api('PATCH', `/five-s-areas/${area.id}`, {
    owner_employee_id: ownerEmployeeId,
    qms_profile_id: profileId,
    qms_operational_control_id: controlId,
    assessment_objective:
      'Menjaga area produksi tetap tertata sesuai standar 5S.',
    success_criteria: 'Skor 5S minimal 4 untuk setiap kriteria.',
    evidence_expectation: 'Foto sebelum dan sesudah serta checklist patroli.',
  });
  log('= 5S area QMS defaults updated');
  return area;
}

async function ensureMasterData({ units, employees }) {
  const iso = await ensureIso9001();
  const profile = await ensureQmsProfile(iso.version.id);
  const retention = await ensureRetentionClass();
  const bank = await ensureQuestionBank(iso.version.id);
  const checklist = await ensureChecklist(bank.id);
  const programme = await ensureAuditProgramme({
    unitId: units['Produksi Inject'].id,
    ownerEmployeeId: employees['demo.audit.head'].employeeId,
    profileId: profile.id,
    retentionClassId: retention.id,
  });

  const p3Process = await findProcess(units['Produksi Inject'].id, 'DEMO-BP-P3');
  const p3Control = await ensureOperationalControl({
    code: 'DEMO-OPC-P3',
    name: 'Kontrol Operasional P3 Produksi Inject',
    unitId: units['Produksi Inject'].id,
    ownerEmployeeId: employees['demo.p3.leader'].employeeId,
    profileId: profile.id,
    processId: p3Process,
    scope: 'Proses produksi inject dan dokumentasinya.',
    criteria: 'Setiap shift memenuhi standar kerja dan bukti terdokumentasi.',
    resources: 'Tenaga kerja terlatih, mesin, dan formulir standar shift.',
    monitoring: 'Pemeriksaan standar kerja setiap shift oleh pemimpin shift.',
    exceptionPath: 'Eskalasi ke koordinator P3 dan QA bila standar tidak terpenuhi.',
  });
  const lsw = await ensureLsw({
    unitId: units['Produksi Inject'].id,
    employeeId: employees['demo.p3.leader'].employeeId,
    profileId: profile.id,
    controlId: p3Control.id,
    code: 'DEMO-LSW-P3',
  });

  const areaUnit = units['Area Produksi A'];
  const s5Process = await findProcess(areaUnit.id, 'DEMO-BP-5S');
  const s5Control = await ensureOperationalControl({
    code: 'DEMO-OPC-5S',
    name: 'Kontrol Operasional 5S Area Produksi A',
    unitId: areaUnit.id,
    ownerEmployeeId: employees['demo.5s.coordinator'].employeeId,
    profileId: profile.id,
    processId: s5Process,
    scope: 'Area produksi A dan fasilitas pendukungnya.',
    criteria: 'Setiap kriteria 5S mencapai skor minimal 4.',
    resources: 'Alat kebersihan, label visual, dan checklist patroli.',
    monitoring: 'Patroli 5S terjadwal dan penilaian assessor.',
    exceptionPath: 'Tindakan perbaikan bila skor di bawah kriteria.',
  });
  const area = await ensureFiveSArea({
    ownerEmployeeId: employees['demo.5s.coordinator'].employeeId,
    profileId: profile.id,
    controlId: s5Control.id,
  });

  Object.assign(resolved.master, {
    'DEMO-ISO9001': iso.standard.id,
    'DEMO-ISO9001-VERSION': iso.version.id,
    'DEMO-QMS-ISO9001': profile.id,
    'DEMO-AUDIT-7Y': retention.id,
    'DEMO-QB-ISO9001': bank.id,
    'DEMO-CHK-ISO9001': checklist.template.id,
    'DEMO-CHK-ISO9001-VERSION': checklist.versionId,
    'DEMO-PRG-IA-2026': programme.id,
    'DEMO-OPC-P3': p3Control.id,
    'DEMO-LSW-P3': lsw.id,
    'DEMO-OPC-5S': s5Control.id,
    'AREA-5S-UJI': area.id,
  });
  log('= master data ready');
}

const demoPdf = Buffer.from(
  '%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n',
);

async function loginCookie(username, password) {
  const response = await fetch(`${baseUrl}/auth/login`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ username, password }),
  });
  if (!response.ok) {
    const text = await response.text();
    throw new Error(`Login ${username} -> ${response.status}: ${text}`);
  }
  const setCookie = response.headers.get('set-cookie');
  if (!setCookie) {
    throw new Error(`Login ${username} did not return an aims_session cookie`);
  }
  return setCookie.split(';')[0];
}

async function asUser(username, action) {
  const previous = cookie;
  cookie = await loginCookie(username, demoPassword);
  try {
    return await action();
  } finally {
    cookie = previous;
  }
}

async function findByTitle(path, title) {
  const rows = await list(path, { page_size: '500' });
  return rows.find((row) => row.title === title);
}

async function upload(path, bytes, options) {
  const params = options.role
    ? `?${new URLSearchParams({ evidence_role: options.role }).toString()}`
    : '';
  const response = await fetch(`${baseUrl}${path}${params}`, {
    method: 'POST',
    headers: {
      accept: 'application/json',
      cookie,
      'content-type': options.contentType,
      'content-length': String(bytes.length),
      'x-file-name': options.fileName,
      'idempotency-key': options.idempotencyKey,
    },
    body: bytes,
  });
  if (!response.ok) {
    const text = await response.text();
    throw new Error(`POST ${path} evidence -> ${response.status}: ${text}`);
  }
  return response.json();
}

async function ensureDemoAudit({ units }) {
  const title = 'DEMO - Audit Internal Produksi Q4 2026';
  let plan = await findByTitle('/audit-plans', title);
  if (!plan) {
    plan = await asUser('demo.audit.head', () =>
      api('POST', '/audit-plans', {
        audit_program_id: resolved.master['DEMO-PRG-IA-2026'],
        title,
        objective: 'Memastikan proses produksi memenuhi persyaratan ISO 9001.',
        audit_type: 'internal',
        organization_unit_id: units['Produksi Inject'].id,
        planned_start: '2026-10-01',
        planned_end: '2026-10-31',
        lead_auditor_user_id: resolved.users['demo.audit.head'].userId,
        risk_basis: 'Risiko proses produksi dan dokumentasi shift.',
        process_importance: 'Proses inti produksi inject.',
        previous_results_summary: 'Belum ada audit internal pada periode ini.',
        scope_basis: 'Seluruh lini produksi inject dan dokumentasinya.',
        changes_affecting_qms: 'Perubahan standar kerja shift produksi.',
        audit_criteria: 'ISO 9001:2015 klausul 8 dan standar internal.',
      }),
    );
    log('+ demo audit plan');
  }

  let detail = await api('GET', `/audit-plans/${plan.id}`);
  if (['draft', 'planned', 'rescheduled'].includes(detail.status)) {
    const scopes = detail.scopes ?? [];
    if (!scopes.some((row) => row.organization_unit_id === units['Produksi Inject'].id)) {
      await asUser('demo.audit.head', () =>
        api('POST', '/audit-scopes', {
          audit_plan_id: plan.id,
          organization_unit_id: units['Produksi Inject'].id,
          iso_standard_version_id: resolved.master['DEMO-ISO9001-VERSION'],
          description: 'Audit lini produksi inject dan dokumentasi standarnya.',
        }),
      );
      log('+ demo audit scope');
    }
    const auditors = detail.auditors ?? [];
    const auditorTeam = [
      {
        username: 'demo.audit.head',
        role: 'Lead Auditor',
        isLead: true,
      },
      {
        username: 'demo.audit.member',
        role: 'Auditor',
        isLead: false,
      },
    ];
    for (const member of auditorTeam) {
      const userId = resolved.users[member.username].userId;
      if (auditors.some((row) => row.user_id === userId)) {
        continue;
      }
      await asUser('demo.audit.head', () =>
        api('POST', '/audit-auditors', {
          audit_plan_id: plan.id,
          user_id: userId,
          employee_id: resolved.users[member.username].employeeId,
          auditor_role: member.role,
          is_lead: member.isLead,
          independence_confirmed: true,
          independence_statement:
            'Tidak memiliki konflik kepentingan dengan auditee.',
          competence_basis:
            'Training auditor internal dan pengalaman audit sebelumnya.',
        }),
      );
      log(`+ demo audit auditor ${member.username}`);
    }
    const schedules = detail.schedules ?? [];
    if (schedules.length === 0) {
      await asUser('demo.audit.head', () =>
        api('POST', '/audit-schedules', {
          audit_plan_id: plan.id,
          scheduled_start: '2026-10-05T08:00:00+07:00',
          scheduled_end: '2026-10-05T12:00:00+07:00',
          location: 'Ruang rapat Produksi Inject',
        }),
      );
      log('+ demo audit schedule');
    }
  }

  detail = await api('GET', `/audit-plans/${plan.id}`);
  if (detail.status === 'draft') {
    await asUser('demo.audit.head', () =>
      api('POST', `/audit-plans/${plan.id}/transitions/plan`, {}),
    );
    detail = await api('GET', `/audit-plans/${plan.id}`);
  }
  if (['planned', 'rescheduled'].includes(detail.status)) {
    await asUser('demo.audit.head', () =>
      api('POST', `/audit-plans/${plan.id}/transitions/schedule`, {}),
    );
    detail = await api('GET', `/audit-plans/${plan.id}`);
  }
  if (detail.status === 'scheduled') {
    await asUser('demo.audit.member', () =>
      api('POST', `/audit-plans/${plan.id}/transitions/start`, {
        audit_checklist_template_version_id:
          resolved.master['DEMO-CHK-ISO9001-VERSION'],
        auditee_organization_unit_id: units['Produksi Inject'].id,
      }),
    );
    log('+ start demo audit');
  }
  return plan;
}

async function ensure5STemplateVersion(templateId) {
  let detail = await api('GET', `/five-s-templates/${templateId}`);
  const incomplete = (criteria) =>
    criteria.some(
      (criterion) =>
        !criterion.acceptance_criteria?.trim() ||
        (criterion.evidence_required && !criterion.evidence_guidance?.trim()),
    );
  const current = (detail.versions ?? []).find(
    (version) => version.id === detail.current_version_id,
  );
  if (current) {
    const currentDetail = await api(
      'GET',
      `/five-s-templates/${templateId}?version_id=${current.id}`,
    );
    if (!incomplete(currentDetail.selected_version?.criteria ?? [])) {
      return current.id;
    }
  }
  let draft = (detail.versions ?? []).find(
    (version) => version.status === 'draft',
  );
  if (!draft) {
    draft = await api('POST', `/five-s-templates/${templateId}/versions`, {});
    log('+ 5S draft template version');
  }
  const draftDetail = await api(
    'GET',
    `/five-s-templates/${templateId}?version_id=${draft.id}`,
  );
  const criteria = draftDetail.selected_version?.criteria ?? [];
  let repaired = 0;
  for (const criterion of criteria) {
    if (!criterion.acceptance_criteria?.trim()) {
      await api('PATCH', `/five-s-criteria/${criterion.id}`, {
        acceptance_criteria: `Kriteria ${criterion.criterion_no} terpenuhi sesuai standar 5S.`,
        evidence_guidance:
          criterion.evidence_guidance?.trim() ||
          `Foto area dan checklist patroli untuk kriteria ${criterion.criterion_no}.`,
      });
      repaired += 1;
    } else if (
      criterion.evidence_required &&
      !criterion.evidence_guidance?.trim()
    ) {
      await api('PATCH', `/five-s-criteria/${criterion.id}`, {
        evidence_guidance: `Foto area dan checklist patroli untuk kriteria ${criterion.criterion_no}.`,
      });
      repaired += 1;
    }
  }
  if (repaired > 0) {
    log(`+ completed ${repaired} 5S criteria`);
  }
  await api('POST', `/five-s-template-versions/${draft.id}/publish`, {});
  log('+ published 5S template version');
  return draft.id;
}

async function ensureDemoFiveS({ units }) {
  const title = 'DEMO - Patroli 5S Produksi A';
  const area = await api(
    'GET',
    `/five-s-areas/${resolved.master['AREA-5S-UJI']}`,
  );
  if (!area.five_s_template_id) {
    throw new Error('5S area has no template to schedule against');
  }
  const templateVersionId = await ensure5STemplateVersion(
    area.five_s_template_id,
  );
  let schedule = await findByTitle('/five-s-schedules', title);
  if (!schedule) {
    schedule = await asUser('demo.5s.coordinator', () =>
      api('POST', '/five-s-schedules', {
        five_s_area_id: resolved.master['AREA-5S-UJI'],
        title,
        scheduled_start: '2026-12-20T08:00:00+07:00',
        assessor_user_id: resolved.users['demo.5s.assessor'].userId,
      }),
    );
    log('+ demo 5S schedule');
  }
  if (
    schedule.status === 'planned' &&
    schedule.five_s_template_version_id !== templateVersionId
  ) {
    schedule = await asUser('demo.5s.coordinator', () =>
      api('PATCH', `/five-s-schedules/${schedule.id}`, {
        five_s_template_version_id: templateVersionId,
      }),
    );
    log('= demo 5S schedule moved to the current template version');
  }
  if (schedule.status === 'planned') {
    await asUser('demo.5s.coordinator', () =>
      api('POST', `/five-s-schedules/${schedule.id}/transitions/schedule`, {}),
    );
    log('+ schedule demo 5S');
  }
  return schedule;
}

async function findP3TemplateVersion() {
  const templates = await list('/p3-templates', { page_size: '100' });
  for (const template of templates) {
    const detail = await api('GET', `/p3-templates/${template.id}`);
    const versions = detail.versions ?? [];
    const published =
      versions.find(
        (row) =>
          row.status === 'published' && row.id === template.current_version_id,
      ) ?? versions.find((row) => row.status === 'published');
    if (!published) {
      continue;
    }
    const withCriteria = await api(
      'GET',
      `/p3-templates/${template.id}?version_id=${published.id}`,
    );
    const criteria = withCriteria.selected_version?.criteria ?? [];
    if (criteria.length === 0) {
      continue;
    }
    const incomplete = criteria.some(
      (criterion) =>
        !criterion.acceptance_criteria ||
        (criterion.evidence_required && !criterion.evidence_guidance),
    );
    if (!incomplete) {
      return published.id;
    }
  }
  throw new Error('No published P3 template version with complete criteria was found');
}

async function ensureDemoP3({ units }) {
  const title = 'DEMO - P3 Pemimpin Shift Produksi';
  let schedule = await findByTitle('/p3-schedules', title);
  if (!schedule) {
    const lsw = await api(
      'GET',
      `/leader-standard-work/${resolved.master['DEMO-LSW-P3']}`,
    );
    const templateVersionId = await findP3TemplateVersion();
    schedule = await asUser('demo.p3.coordinator', () =>
      api('POST', '/p3-schedules', {
        leader_employee_id: lsw.employee_id,
        leader_standard_work_id: lsw.id,
        title,
        scheduled_start: '2026-12-21T08:00:00+07:00',
        assessor_user_id: resolved.users['demo.p3.assessor'].userId,
        p3_template_version_id: templateVersionId,
        organization_unit_id: lsw.organization_unit_id,
        qms_profile_id: lsw.qms_profile_id,
        qms_operational_control_id: lsw.qms_operational_control_id,
        assessment_objective: lsw.teaching_objective,
        success_criteria: lsw.success_criteria,
        evidence_expectation: lsw.evidence_expectation,
      }),
    );
    log('+ demo P3 schedule');
  }
  if (schedule.status === 'planned') {
    await asUser('demo.p3.coordinator', () =>
      api('POST', `/p3-schedules/${schedule.id}/transitions/schedule`, {}),
    );
    log('+ schedule demo P3');
  }
  return schedule;
}

async function ensureDemoCapa({ units }) {
  const findingTitle = 'DEMO - Temuan CAPA Produksi';
  let finding = await findByTitle('/findings', findingTitle);
  if (!finding) {
    finding = await asUser('demo.audit.head', () =>
      api('POST', '/findings', {
        title: findingTitle,
        organization_unit_id: units['Produksi Inject'].id,
        description:
          'Log shift produksi belum lengkap dan tidak dapat ditelusuri.',
        due_date: '2026-12-31',
      }),
    );
    log('+ demo finding');
  }
  let findingDetail = await api('GET', `/findings/${finding.id}`);
  if (findingDetail.status === 'open') {
    await asUser('demo.audit.head', () =>
      api('POST', `/findings/${finding.id}/transitions/assign`, {
        assignee_user_id: resolved.users['demo.capa.owner'].userId,
        assignee_employee_id: resolved.users['demo.capa.owner'].employeeId,
        assignee_organization_unit_id: units['Produksi Inject'].id,
      }),
    );
    findingDetail = await api('GET', `/findings/${finding.id}`);
    log('+ assign demo finding');
  } else if (
    findingDetail.assignment?.assignee_user_id !==
    resolved.users['demo.capa.owner'].userId
  ) {
    log('! demo finding is already handled by another owner');
  }

  const capaTitle = 'DEMO - CAPA Produksi';
  let capa = await findByTitle('/corrective-actions', capaTitle);
  if (!capa) {
    capa = await asUser('demo.capa.owner', () =>
      api('POST', `/findings/${finding.id}/corrective-actions`, {
        title: capaTitle,
        description: 'Perbaiki dan lengkapi log shift produksi.',
        action_type: 'Corrective',
        planned_start: '2026-12-21',
        due_date: '2026-12-31',
      }),
    );
    log('+ demo CAPA');
  }
  let capaDetail = await api('GET', `/corrective-actions/${capa.id}`);
  if (!(capaDetail.root_causes ?? []).some((row) => row.is_primary)) {
    await asUser('demo.capa.owner', () =>
      api('POST', `/corrective-actions/${capa.id}/root-causes`, {
        method: '5 Why',
        cause_description:
          'Standar shift belum diperbarui setelah perubahan proses.',
        is_primary: true,
      }),
    );
    log('+ demo CAPA root cause');
  }
  for (const [from, action] of [
    ['open', 'analyze'],
    ['root_cause_analysis', 'plan'],
    ['action_planned', 'implement'],
  ]) {
    if (capaDetail.status !== from) {
      continue;
    }
    await asUser('demo.capa.owner', () =>
      api('POST', `/corrective-actions/${capa.id}/transitions/${action}`, {}),
    );
    capaDetail = await api('GET', `/corrective-actions/${capa.id}`);
    log(`+ demo CAPA ${action}`);
  }
  if (capaDetail.status === 'implementation') {
    const evidence = await api(
      'GET',
      `/corrective-actions/${capa.id}/evidence`,
    );
    if (!Array.isArray(evidence) || evidence.length === 0) {
      await asUser('demo.capa.owner', () =>
        upload(`/corrective-actions/${capa.id}/evidence`, demoPdf, {
          fileName: 'demo-capa.pdf',
          contentType: 'application/pdf',
          idempotencyKey: `demo-capa-evidence-${capa.id}`,
          role: 'after',
        }),
      );
      log('+ demo CAPA evidence');
    }
    await asUser('demo.capa.owner', () =>
      api('POST', `/corrective-actions/${capa.id}/transitions/submit`, {}),
    );
    log('+ submit demo CAPA');
  }
  return { finding, capa };
}

async function ensureDemoAuditCapa({ units, auditPlan }) {
  const findingTitle = 'DEMO - Temuan Audit Produksi';
  let finding = await findByTitle('/findings', findingTitle);
  if (!finding) {
    finding = await asUser('demo.audit.manager', () =>
      api('POST', '/findings', {
        audit_plan_id: auditPlan.id,
        title: findingTitle,
        organization_unit_id: units['Produksi Inject'].id,
        description:
          'Kebocoran berulang pada line produksi ditemukan saat perencanaan audit.',
        due_date: '2026-12-31',
      }),
    );
    log('+ demo audit finding');
  }
  let findingDetail = await api('GET', `/findings/${finding.id}`);
  if (findingDetail.status === 'open') {
    await asUser('demo.audit.manager', () =>
      api('POST', `/findings/${finding.id}/transitions/assign`, {
        assignee_user_id: resolved.users['demo.capa.owner'].userId,
        assignee_employee_id: resolved.users['demo.capa.owner'].employeeId,
        assignee_organization_unit_id: units['Produksi Inject'].id,
      }),
    );
    log('+ assign demo audit finding');
  }

  const capaTitle = 'DEMO - CAPA Audit Produksi';
  let capa = await findByTitle('/corrective-actions', capaTitle);
  if (!capa) {
    capa = await asUser('demo.capa.owner', () =>
      api('POST', `/findings/${finding.id}/corrective-actions`, {
        title: capaTitle,
        description: 'Tindak lanjut temuan yang tertaut ke rencana audit.',
        action_type: 'Corrective',
        planned_start: '2026-12-21',
        due_date: '2026-12-31',
      }),
    );
    log('+ demo audit CAPA');
  }
  return { finding, capa };
}

export async function ensureDemoRecords({ units }) {
  const auditPlan = await ensureDemoAudit({ units });
  await ensureDemoFiveS({ units });
  await ensureDemoP3({ units });
  await ensureDemoCapa({ units });
  await ensureDemoAuditCapa({ units, auditPlan });
  log('= demo records ready');
}

function printDryRun() {
  log(
    `Demo seed plan: ${demoUsers.length} users, ${demoScopes.length} scopes, ${masterDataPlan().length} master-data steps`,
  );
  log('\nUsers');
  for (const user of demoUsers) {
    log(
      `- ${user.username} | ${user.displayName} | ${user.roleCode} | ${user.scopeCodes.join(', ')}`,
    );
  }
  log('\nAccess scopes');
  for (const scope of demoScopes) {
    log(`- ${scope.code} -> ${scope.unitName}`);
  }
  log('\nMaster data');
  for (const entry of masterDataPlan()) {
    log(`- ${entry.kind}: ${labelFor(entry)}`);
  }
  log('\nRecords (created after master data)');
  for (const entry of demoRecordPlan()) {
    log(`- ${entry.module}: ${entry.title} (${entry.detail})`);
  }
  log('\nNo writes performed (--dry-run).');
}

function loadEnv() {
  baseUrl = (process.env.AIMS_BASE_URL ?? '').replace(/\/+$/, '');
  adminUsername = process.env.ADMIN_USERNAME ?? '';
  adminPassword = process.env.ADMIN_PASSWORD ?? '';
  demoPassword = process.env.DEMO_PASSWORD ?? '';
  if (!baseUrl) {
    throw new Error('AIMS_BASE_URL is required (for example http://host:3200/api/v1)');
  }
  if (!adminUsername || !adminPassword) {
    throw new Error('ADMIN_USERNAME and ADMIN_PASSWORD are required');
  }
  if (!demoPassword) {
    throw new Error('DEMO_PASSWORD is required');
  }
  if (demoPassword.length < 8) {
    throw new Error('DEMO_PASSWORD must be at least 8 characters');
  }
}

async function main() {
  dryRun = process.argv.includes('--dry-run');
  if (dryRun) {
    printDryRun();
    return;
  }
  if (process.env.SEED_CONFIRM !== 'yes') {
    throw new Error('Set SEED_CONFIRM=yes to write demo data');
  }
  loadEnv();
  await login();
  log('= logged in as admin');

  const unitNames = new Set([
    ...demoUsers.map((user) => user.unitName),
    ...demoScopes.map((scope) => scope.unitName),
  ]);
  const units = {};
  for (const name of unitNames) {
    units[name] = await findUnit(name);
  }
  log(`= ${Object.keys(units).length} organization units resolved`);

  const roleCodes = [...new Set(demoUsers.map((user) => user.roleCode))];
  const roles = {};
  for (const code of roleCodes) {
    roles[code] = await findRole(code);
  }
  log(`= ${Object.keys(roles).length} roles resolved`);

  const scopeIds = {};
  for (const scope of demoScopes) {
    const row = await ensureScope(scope, units[scope.unitName].id);
    scopeIds[scope.code] = row.id;
    resolved.scopes[scope.code] = row.id;
  }

  const employees = {};
  const users = {};
  for (const spec of demoUsers) {
    const employee = await ensureEmployee(units[spec.unitName].id, spec);
    employees[spec.username] = {
      employeeId: employee.id,
      employeeNumber: spec.employeeNumber,
    };
    const user = await ensureUser(spec, employee.id);
    users[spec.username] = { userId: user.id };
    await ensureUserRole(user.id, roles[spec.roleCode].id);
    for (const code of spec.scopeCodes) {
      await ensureUserScope(user.id, scopeIds[code]);
    }
    resolved.users[spec.username] = {
      userId: user.id,
      employeeId: employee.id,
    };
    log(`= ${spec.username} ready`);
  }

  await ensureMasterData({ units, employees });
  await ensureDemoRecords({ units });

  const output = {
    runAt: new Date().toISOString(),
    baseUrl,
    users: resolved.users,
    scopes: resolved.scopes,
    master: resolved.master,
  };
  writeFileSync(
    new URL('./.seed-demo-last-run.json', import.meta.url),
    `${JSON.stringify(output, null, 2)}\n`,
  );
  log('= wrote tool/.seed-demo-last-run.json');
}

if (
  process.argv[1] &&
  import.meta.url === pathToFileURL(process.argv[1]).href
) {
  main().catch((error) => {
    console.error(error.message);
    process.exitCode = 1;
  });
}
