// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import sql from 'mssql';
import { config } from './config.js';

export { sql };

let pool: Promise<sql.ConnectionPool> | undefined;

// One lazy pool for the whole process xd
export function getPool(): Promise<sql.ConnectionPool> {
  if (pool) return pool;
  const p = new sql.ConnectionPool({
    server: config.db.server,
    port: config.db.port,
    database: config.db.database,
    user: config.db.user,
    password: config.db.password,
    options: { trustServerCertificate: config.db.trustServerCertificate, encrypt: true },
    connectionTimeout: 15000,
    requestTimeout: 20000,
    // The acquire and create timeouts exceed the 5 s lock timeout of the procedures, so a request waiting on a lock fails with its SQL error first, not as a pool
    // timeout; validateConnection 'socket' drops a dead connection when it is borrowed (mssql 12) xd
    pool: { max: 20, min: 2, idleTimeoutMillis: 300000, acquireTimeoutMillis: 15000, createTimeoutMillis: 15000 },
    validateConnection: 'socket',
  });
  // Logs no credentials: only the error name, code and the first 120 characters of the message, which can name the host and port (for example "Failed to connect to localhost:1433") xd
  p.on('error', (e) => console.warn('db pool error', (e as Error)?.name, (e as { code?: string })?.code ?? '', String((e as Error)?.message ?? '').slice(0, 120)));
  pool = p
    .connect()
    .catch((e) => {
      pool = undefined; // allow a retry on the next request xd
      throw e;
    });
  return pool;
}

// Closes the pool if it was ever created (graceful shutdown) xd
export async function closePool(): Promise<void> {
  if (!pool) return;
  const current = pool;
  pool = undefined;
  try {
    await (await current).close();
  } catch {
    // never connected: nothing to close xd
  }
}

export interface ProcInput {
  type: sql.ISqlTypeFactoryWithNoParams | sql.ISqlType;
  value: unknown;
}

// Calls a stored procedure with typed inputs; returns its recordsets xd
// retryDeadlock: retry once after ~100 ms on deadlock victim (1205); meant for idempotent reads xd
export async function execProc<T = Record<string, unknown>>(name: string, inputs: Record<string, ProcInput> = {}, opts: { retryDeadlock?: boolean } = {}): Promise<T[][]> {
  const run = async () => {
    const req = (await getPool()).request();
    for (const [key, { type, value }] of Object.entries(inputs)) req.input(key, type, value);
    return (await req.execute(name)).recordsets as unknown as T[][];
  };
  try {
    return await run();
  } catch (e) {
    if (opts.retryDeadlock && (e as { number?: number } | null)?.number === 1205) {
      await new Promise((r) => setTimeout(r, 100));
      return run();
    }
    throw e;
  }
}

// SELECT on views only; never use it for writes xd
export async function query<T = Record<string, unknown>>(text: string): Promise<T[]> {
  const result = await (await getPool()).request().query(text);
  return result.recordset as unknown as T[];
}
