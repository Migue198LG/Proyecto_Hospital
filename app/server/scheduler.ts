// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import { config } from './config.js';
import { execProc, sql } from './db.js';
import { PARAMS, PROC_RUN_SWEEPS } from './dbNames.js';

const INTERVAL_MS = 60_000;
const FIRST_RUN_MS = 10_000;
const MIN_GAP_MS = 15_000; // requestSweep skips a sweep that succeeded less than this ago; the timer tick never does, so a sweep runs at most 60 s apart xd

// Test seams: the procedure caller and the clock, replaced only by the tests; the production behavior is unchanged xd
let exec: typeof execProc = execProc;
let clock: () => number = Date.now;
export function setSchedulerTestHooks(hooks: { exec?: typeof execProc; clock?: () => number }): void {
  exec = hooks.exec ?? execProc;
  clock = hooks.clock ?? Date.now;
  lastSuccessAt = undefined;
  failing = false;
  warned.clear();
}
let lastSuccessAt: number | undefined;
const recent = () => lastSuccessAt !== undefined && clock() - lastSuccessAt < MIN_GAP_MS;

let timer: NodeJS.Timeout | undefined;
let first: NodeJS.Timeout | undefined;
let inFlight: Promise<void> | undefined;
const warned = new Set<string>();
let failing = false;

// One sweep run: expires unpaid holds, marks the automatic consultation no-show (D-91) and completes simulated refunds (D-89, D-38); never two at once.
// The timer calls it directly and ignores MIN_GAP_MS: a read that asked for a sweep at T+46 must not push the next tick from T+60 to T+120 xd
export async function runOnce(): Promise<void> {
  if (inFlight) return;
  inFlight = (async () => {
    try {
      const [counts] = await exec<{ expiredCount?: number; noShowCount?: number; completedRefunds?: number }>(PROC_RUN_SWEEPS, { [PARAMS.refundDelayMinutes]: { type: sql.Int, value: config.refundSimulatedDelayMinutes } });
      lastSuccessAt = clock();
      // Evidence for the demonstration: the server, not a script, did the work. Silent when nothing changed, so the log does not fill every minute xd
      const row = counts?.[0];
      const expired = Number(row?.expiredCount ?? 0);
      const noShow = Number(row?.noShowCount ?? 0);
      const refunds = Number(row?.completedRefunds ?? 0);
      if (expired + noShow + refunds > 0) console.log(`Sweep: ${expired} expired (8 h), ${noShow} no-show (+15 min), ${refunds} refunds completed`);
      if (failing) {
        failing = false;
        warned.clear();
        console.log('Sweeps recovered.');
      }
    } catch (e) {
      // Warn once per SQL error number (or driver code when there is none), so a down database does not flood the log
      // but a new cause, such as a denied permission after a transient busy agenda, is still reported xd
      const err = e as { code?: string; number?: number; message?: string };
      const key = err.number !== undefined ? String(err.number) : err.code ?? 'unknown';
      failing = true;
      if (!warned.has(key)) {
        warned.add(key);
        console.warn(`Sweep failed (${key}): ${String(err.message ?? '').slice(0, 200)}; the next runs stay silent for this cause until a sweep succeeds.`);
      }
    } finally {
      inFlight = undefined;
    }
  })();
  await inFlight;
}

// Asks for a sweep without waiting for it (D-89: reading the data also applies the sweeps). Skipped while one runs or after a recent success; never throws xd
export function requestSweep(): void {
  if (inFlight || recent()) return;
  void runOnce().catch(() => undefined);
}

// Database mode only: the sweeps also run on read/write inside the procedures, this timer covers idle periods xd
export function startScheduler(): void {
  if (config.useMocks || timer) return;
  console.log(`Sweeps every 60 s (expiration, automatic no-show, refunds after ${config.refundSimulatedDelayMinutes} min)`);
  first = setTimeout(() => void runOnce(), FIRST_RUN_MS);
  timer = setInterval(() => void runOnce(), INTERVAL_MS);
  first.unref();
  timer.unref();
}

// Clears the timers and waits for the run in flight, so the pool is not closed under it xd
export async function stopScheduler(): Promise<void> {
  if (timer) clearInterval(timer);
  if (first) clearTimeout(first);
  timer = undefined;
  first = undefined;
  await inFlight;
}
