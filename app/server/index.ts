// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import { config } from './config.js';
import { closePool, getPool } from './db.js';
import { createApp } from './app.js';
import { startScheduler, stopScheduler } from './scheduler.js';

const app = createApp();

if (config.useMocks) {
  console.log('Mode: mocks');
} else {
  console.log(`Mode: database (${config.db.server}:${config.db.port}, db ${config.db.database}, user ${config.db.user || '(none)'})`);
  console.log('Identity: sessions in the database (012_identidad_sesiones.sql); there are no demo actors any more (D-87 ended with the cut-over).');
}

const server = app.listen(config.port, (err?: Error) => {
  if (err) return; // Express 5 also passes listen errors here; the 'error' handler below reports them xd
  const { hospitalCidrs, trustedProxies } = config.network;
  console.log(`Hospital network CIDRs: ${hospitalCidrs.length}; trusted proxies: ${trustedProxies.length}`);
  if (hospitalCidrs.length === 0) console.warn('WARNING: HOSPITAL_NETWORK_CIDRS is empty; staff routes deny every request (fail closed).');
  console.log(`Server on http://localhost:${config.port} (${config.useMocks ? 'mocks' : 'database'})`);
  if (!config.useMocks) {
    void checkPrivileges();
    startScheduler();
  }
});
server.requestTimeout = 30000;
server.headersTimeout = 31000;

server.on('error', (err: NodeJS.ErrnoException) => {
  console.error(err.code === 'EADDRINUSE' ? `Port ${config.port} is already in use` : `Server error: ${err.message}`);
  process.exit(1);
});

// Database mode: warn loudly if the login is too powerful (D-51) xd
async function checkPrivileges(): Promise<void> {
  try {
    const r = await (await getPool()).request().query('SELECT IS_SRVROLEMEMBER(\'sysadmin\') AS sa, IS_MEMBER(\'db_owner\') AS dbo');
    const row = r.recordset[0] as { sa: number | null; dbo: number | null } | undefined;
    if (row?.sa === 1 || row?.dbo === 1) {
      console.warn('WARNING: ################ the DB login is sysadmin or db_owner; the app should run as app_hospital with EXECUTE/SELECT only, D-51 ################');
    }
  } catch (e) {
    console.warn('Privilege check skipped:', (e as { code?: string }).code ?? 'error');
  }
}

let shuttingDown = false;
function shutdown(): void {
  if (shuttingDown) return;
  shuttingDown = true;
  setTimeout(() => process.exit(1), 10000).unref();
  // Stop accepting; exit only after in-flight requests finish, then close the pool. xd
  server.close(() => {
    void stopScheduler().then(closePool).then(() => process.exit(0));
  });
  server.closeIdleConnections?.(); // idle keep-alive sockets must not hold the shutdown xd
}
process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
