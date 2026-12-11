// Owner: server/DB team (project owner). Changes through a reviewed PR.
// Reception records a customer without an account (044, UI-R07, D-58, D-70): the body rules of parseWalkInBody. The SQL is tested in SSMS.
import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

process.env.USE_MOCKS = 'true';
const { parseWalkInBody } = await import('../routes/registration.js');

const TODAY = '2026-12-09';
const adult = { firstName: 'Flor', lastNamePaternal: 'Nueva', gender: 'female', birthDate: '1990-05-01', phone: '5551234567' };
const guardian = { firstName: 'Rosa', lastNamePaternal: 'Nueva', gender: 'female', birthDate: '1980-01-01', relationship: 'madre', contactEmail: 'rosa@correo.demo' };
const code = (fn: () => unknown) => { try { fn(); return 'ok'; } catch (e) { return (e as { code?: string }).code; } };

describe('parseWalkInBody (usp_registrar_cliente_sin_cuenta rules)', () => {
  it('an adult needs exactly one contact and no guardian', () => {
    assert.equal(parseWalkInBody(adult, TODAY).guardian, null);
    assert.equal(code(() => parseWalkInBody({ ...adult, phone: undefined }, TODAY)), 'VALIDATION_ERROR');
    assert.equal(code(() => parseWalkInBody({ ...adult, contactEmail: 'a@b.mx' }, TODAY)), 'VALIDATION_ERROR');
    assert.equal(code(() => parseWalkInBody({ ...adult, guardian }, TODAY)), 'WALK_IN_GUARDIAN_RULE');
  });
  it('a minor needs an adult guardian with one contact, and may leave no contact of its own', () => {
    const minor = { ...adult, birthDate: '2015-03-03', phone: undefined };
    assert.equal(code(() => parseWalkInBody(minor, TODAY)), 'WALK_IN_GUARDIAN_RULE');
    assert.equal(parseWalkInBody({ ...minor, guardian }, TODAY).guardian?.relationship, 'madre');
    assert.equal(code(() => parseWalkInBody({ ...minor, guardian: { ...guardian, birthDate: '2010-01-01' } }, TODAY)), 'WALK_IN_GUARDIAN_RULE');
    assert.equal(code(() => parseWalkInBody({ ...minor, guardian: { ...guardian, contactEmail: undefined } }, TODAY)), 'VALIDATION_ERROR');
  });
  it('turns 18 on the birthday itself', () => {
    assert.equal(parseWalkInBody({ ...adult, birthDate: '2008-12-09' }, TODAY).guardian, null);
    assert.equal(code(() => parseWalkInBody({ ...adult, birthDate: '2008-12-10' }, TODAY)), 'WALK_IN_GUARDIAN_RULE');
  });
});
