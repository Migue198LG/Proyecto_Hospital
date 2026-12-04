// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import { config } from './config.js';
import { execProc, sql } from './db.js';
import { PARAMS, PROC_RUN_SWEEPS } from './dbNames.js';

const INTERVAL_MS = 60_000;
const FIRST_RUN_MS = 10_000;

let timer: NodeJS.Timeout | undefined;
let first: NodeJS.Timeout | undefined;
let inFlight: Promise<void> | undefined;
const warned = new Set<string>();
let failing = false;

// One sweep run: expires unpaid holds, marks the automatic consultation no-show (D-91) and completes simulated refunds (D-89, D-38); never two at once xd
async function runOnce(): Promise<void> {
  if (inFlight) return;
  inFlight = (async () => {
    try {
      await execProc(PROC_RUN_SWEEPS, { [PARAMS.refundDelayMinutes]: { type: sql.Int, value: config.refundSimulatedDelayMinutes } });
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
