// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Refund list read (D-89, rubric 3P 038): reading never calls nor waits for the sweep procedure; the sweep is only requested after the answer was sent. The
// procedure caller and the sweep request are stubbed, so it runs without a database; the SQL side is espanol/DB/pruebas/prueba_concurrencia_reembolsos.sh. xd
import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

process.env.USE_MOCKS = 'true';

const { respondWithRefunds } = await import('../routes/cancellations.js');
const { PROC_LIST_PATIENT_REFUNDS, PROC_RUN_SWEEPS } = await import('../dbNames.js');

describe('GET /api/patients/:id/refunds does not call nor wait for PROC_RUN_SWEEPS', () => {
  it('calls only the list procedure, answers, and only then requests the sweep', async () => {
    const events: string[] = [];
    const calls: string[] = [];
    const exec = async (name: string) => {
      calls.push(name);
      events.push(`exec:${name}`);
      return [[{ refundId: 1, folio: 'CIT-2026-000008', specialty: 'Medicina general', doctor: 'Dr. X', paidAmount: 500, percent: 100, amount: 500, origin: 'doctor', state: 'completed', requestedAt: new Date('2026-12-01T15:00:00Z'), executedAt: null }]] as never;
    };
    await respondWithRefunds(exec as never, () => events.push('sweep-requested'), 7, 12, (items) => events.push(`sent:${items.length}`));
    assert.deepEqual(calls, [PROC_LIST_PATIENT_REFUNDS]);
    assert.ok(!calls.includes(PROC_RUN_SWEEPS));
    assert.deepEqual(events, [`exec:${PROC_LIST_PATIENT_REFUNDS}`, 'sent:1', 'sweep-requested']);
  });

  it('answers even when the sweep request is never resolved (it is not awaited)', async () => {
    let sent = false;
    await respondWithRefunds((async () => [[]]) as never, () => undefined, 7, 12, () => { sent = true; });
    assert.equal(sent, true);
  });
});
