// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Sweep scheduler of the rubric (038): the evidence line "Sweep: ..." only when something changed, no second sweep that a read asks for within 15 s of a success (the
// timer tick ignores that gap, so ticks stay 60 s apart), no overlap while one runs, and a request that never throws. The procedure caller and the clock are stubbed; no database. xd
import assert from 'node:assert/strict';
import { afterEach, beforeEach, describe, it, mock } from 'node:test';

process.env.USE_MOCKS = 'true';

const { requestSweep, runOnce, setSchedulerTestHooks } = await import('../scheduler.js');
const { PROC_RUN_SWEEPS } = await import('../dbNames.js');

let logged: string[] = [];
let calls: string[] = [];
let now = 1_000_000;
const counts = (expiredCount: number, noShowCount: number, completedRefunds: number) => async (name: string) => {
  calls.push(name);
  return [[{ expiredCount, noShowCount, completedRefunds }]] as never;
};

beforeEach(() => {
  logged = [];
  calls = [];
  now = 1_000_000;
  mock.method(console, 'log', (m: unknown) => void logged.push(String(m)));
  mock.method(console, 'warn', () => undefined);
});
afterEach(() => {
  mock.restoreAll();
  setSchedulerTestHooks({});
});

describe('the sweep log line (D3)', () => {
  it('writes one line with the three counts when something changed', async () => {
    setSchedulerTestHooks({ exec: counts(1, 2, 0) as never, clock: () => now });
    await runOnce();
    assert.deepEqual(calls, [PROC_RUN_SWEEPS]);
    assert.deepEqual(logged, ['Sweep: 1 expired (8 h), 2 no-show (+15 min), 0 refunds completed']);
  });

  it('writes nothing when every count is zero', async () => {
    setSchedulerTestHooks({ exec: counts(0, 0, 0) as never, clock: () => now });
    await runOnce();
    assert.equal(calls.length, 1);
    assert.deepEqual(logged, []);
  });
});

describe('requestSweep (D-89: reading asks for a sweep, never waits for it)', () => {
  it('runs once, then not again within 15 s of the success, and runs again after 15 s', async () => {
    setSchedulerTestHooks({ exec: counts(0, 0, 1) as never, clock: () => now });
    const settle = async () => { await new Promise((r) => setImmediate(r)); await new Promise((r) => setImmediate(r)); };
    requestSweep();
    await settle();
    assert.equal(calls.length, 1);
    now += 14_000;
    requestSweep();
    await settle();
    assert.equal(calls.length, 1, 'still inside the 15 s window');
    now += 2_000;
    requestSweep();
    await settle();
    assert.equal(calls.length, 2, 'after 15 s a sweep runs again');
  });

  it('a read at T+46 does not delay the timer tick of T+60: the tick ignores the 15 s gap xd', async () => {
    setSchedulerTestHooks({ exec: counts(0, 0, 0) as never, clock: () => now });
    await runOnce(); // tick at T
    now += 46_000;
    requestSweep(); // a read of /refunds at T+46
    await new Promise((r) => setImmediate(r));
    await new Promise((r) => setImmediate(r));
    assert.equal(calls.length, 2);
    now += 14_000;
    await runOnce(); // tick at T+60, 14 s after the read's sweep
    assert.equal(calls.length, 3, 'the tick of T+60 runs');
  });

  it('does not overlap a sweep in flight and returns before it finishes', async () => {
    let release!: () => void;
    const gate = new Promise<void>((r) => (release = r));
    setSchedulerTestHooks({ exec: (async (name: string) => { calls.push(name); await gate; return [[{ expiredCount: 0, noShowCount: 0, completedRefunds: 0 }]]; }) as never, clock: () => now });
    requestSweep();
    requestSweep();
    await runOnce();
    assert.equal(calls.length, 1);
    release();
    await new Promise((r) => setImmediate(r));
  });

  it('a failure is handled by runOnce: requestSweep does not throw, and the next request retries because there was no success', async () => {
    let n = 0;
    setSchedulerTestHooks({ exec: (async () => { n++; throw Object.assign(new Error('busy'), { number: 51010 }); }) as never, clock: () => now });
    assert.doesNotThrow(() => requestSweep());
    await new Promise((r) => setImmediate(r));
    await new Promise((r) => setImmediate(r));
    requestSweep();
    await new Promise((r) => setImmediate(r));
    await new Promise((r) => setImmediate(r));
    assert.equal(n, 2);
  });
});
