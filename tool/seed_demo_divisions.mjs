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
    displayName: 'Demo User - Verifikator Audit Internal',
    username: 'demo.audit.verifier',
    employeeNumber: 'DEMO-AUD-VERIFIER',
    unitName: 'Internal Audit',
    roleCode: 'AUDIT_VERIFIER',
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
    { kind: 'iso-standard', code: 'DEMO-ISO9001', label: 'ISO 9001 (Demo)' },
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
      kind: 'audit',
      title: 'DEMO - Audit Produksi Inject 2026',
      detail: 'Plan, team, scope, schedule, start execution',
    },
    {
      kind: 'five-s',
      title: 'DEMO - Patroli Area Produksi A',
      detail: 'Schedule on Area Produksi A',
    },
    {
      kind: 'p3',
      title: 'DEMO - P3 Pemimpin Shift Produksi',
      detail: 'Schedule from DEMO-LSW-P3',
    },
    {
      kind: 'finding',
      title: 'DEMO - Log shift belum lengkap',
      detail: 'Finding assigned to the CAPA owner',
    },
    {
      kind: 'capa',
      title: 'DEMO - Perbaiki log shift',
      detail: 'CAPA submitted for verification',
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
    'DEMO-ISO9001',
    {
      code: 'DEMO-ISO9001',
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
  return ensureRecord(
    '/audit-programs',
    'code',
    'DEMO-PRG-IA-2026',
    {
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
    },
  );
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
    log(`- ${entry.kind}: ${entry.title} (${entry.detail})`);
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
  log('= Task 11 records are not created by this command yet');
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
