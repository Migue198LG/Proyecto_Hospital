// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import sql from 'mssql';
import { config } from './config.js';

export { sql };

let pool: Promise<sql.ConnectionPool> | undefined;

// One lazy pool for the whole process xd
export function getPool(): Promise<sql.ConnectionPool> {
  pool ??= new sql.ConnectionPool({
    server: config.db.server,
    port: config.db.port,
    database: config.db.database,
    user: config.db.user,
    password: config.db.password,
    options: { trustServerCertificate: config.db.trustServerCertificate, encrypt: true },
    connectionTimeout: 5000,
  })
    .connect()
    .catch((e) => {
      pool = undefined; // allow a retry on the next request xd
      throw e;
    });
  return pool;
}

export interface ProcInput {
  type: sql.ISqlTypeFactoryWithNoParams | sql.ISqlType;
  value: unknown;
}

// Calls a stored procedure with typed inputs; returns its recordsets xd
export async function execProc<T = Record<string, unknown>>(name: string, inputs: Record<string, ProcInput> = {}): Promise<T[][]> {
  const req = (await getPool()).request();
  for (const [key, { type, value }] of Object.entries(inputs)) req.input(key, type, value);
  const result = await req.execute(name);
  return result.recordsets as unknown as T[][];
}

// SELECT on views only; never use it for writes xd
export async function query<T = Record<string, unknown>>(text: string): Promise<T[]> {
  const result = await (await getPool()).request().query(text);
  return result.recordset as unknown as T[];
}
