import assert from 'node:assert/strict';
import test from 'node:test';

import {
  demoRecordPlan,
  demoScopes,
  demoUsers,
  labelFor,
  masterDataPlan,
} from './seed_demo_divisions.mjs';

test('the demo matrix covers every mobile role and division', () => {
  assert.deepEqual(
    demoUsers.map((user) => user.username),
    [
      'demo.audit.head',
      'demo.audit.member',
      'demo.audit.manager',
      'demo.5s.coordinator',
      'demo.5s.assessor',
      'demo.p3.coordinator',
      'demo.p3.assessor',
      'demo.p3.verifier',
      'demo.p3.leader',
      'demo.capa.owner',
      'demo.capa.verifier',
    ],
  );
  assert.equal(demoScopes.length, 5);
  assert.equal(
    masterDataPlan().find((entry) => entry.code === 'DEMO-QMS-ISO9001').kind,
    'qms-profile',
  );
});

test('every user has one role and at least one scope', () => {
  for (const user of demoUsers) {
    assert.ok(user.displayName.startsWith('Demo User - '));
    assert.ok(user.roleCode);
    assert.ok(user.scopeCodes.length > 0);
    for (const code of user.scopeCodes) {
      assert.ok(
        demoScopes.some((scope) => scope.code === code),
        `${user.username} references unknown scope ${code}`,
      );
    }
  }
  assert.equal(new Set(demoUsers.map((user) => user.username)).size, demoUsers.length);
});

test('the master plan prepares ISO 9001 and the audit programme', () => {
  const plan = masterDataPlan();
  assert.ok(plan.some((entry) => entry.kind === 'iso-standard'));
  assert.ok(plan.some((entry) => entry.kind === 'qms-retention-class'));
  assert.ok(plan.some((entry) => entry.code === 'DEMO-CHK-ISO9001'));
  assert.ok(plan.some((entry) => entry.code === 'DEMO-PRG-IA-2026'));
});

test('the demo record plan covers all four modules with startable states', () => {
  const plan = demoRecordPlan();
  assert.deepEqual(
    plan.map((entry) => entry.module),
    ['audit', 'five-s', 'p3', 'capa'],
  );
  assert.equal(
    plan.find((entry) => entry.module === 'audit').transitions.at(-1),
    'start',
  );
  assert.equal(plan.find((entry) => entry.module === 'capa').evidence, true);
  assert.equal(
    plan.find((entry) => entry.module === 'capa').findingTitle,
    'DEMO - Temuan CAPA Produksi',
  );
  assert.equal(
    plan.find((entry) => entry.module === 'capa').auditFindingTitle,
    'DEMO - Temuan Audit Produksi',
  );
  assert.equal(labelFor({ code: 'A', name: 'B' }), 'A — B');
});
