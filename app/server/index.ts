// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import path from 'node:path';
import express, { type ErrorRequestHandler } from 'express';
import type { Health } from '../shared/contract.js';
import { config } from './config.js';
import { getPool } from './db.js';
import { AppError, toApiError } from './errors.js';
import { appointmentsRouter } from './routes/appointments.js';
import { catalogRouter } from './routes/catalog.js';
import { patientsRouter } from './routes/patients.js';
import { staffRouter } from './routes/staff.js';

const app = express();
app.use(express.json());

app.get('/api/health', async (_req, res) => {
  let body: Health;
  if (config.useMocks) {
    body = { ok: true, db: 'mock' };
  } else {
    try {
      await (await getPool()).request().query('SELECT 1 AS ok');
      body = { ok: true, db: 'up' };
    } catch {
      body = { ok: false, db: 'down' };
    }
  }
  res.status(body.ok ? 200 : 503).json(body);
});

// Staff routes are mounted first and guarded by the hospital-network check (D-03/D-09/D-41) xd
app.use('/api/staff', staffRouter);
app.use('/api', catalogRouter, appointmentsRouter, patientsRouter);
// Unknown API paths answer JSON instead of falling through to the static files xd
app.use('/api', (_req, _res, next) => next(new AppError('NOT_FOUND')));

// Production: serve the built web app (dist/server/server/index.js -> dist/web) xd
const webDir = path.resolve(import.meta.dirname, '../../web');
app.use(express.static(webDir));

// Final handler: logs the real error, answers with a safe Spanish message xd
const onError: ErrorRequestHandler = (err, _req, res, _next) => {
  const { status, body } = toApiError(err);
  if (body.code === 'INTERNAL_ERROR') console.error(err);
  res.status(status).json(body);
};
app.use(onError);

app.listen(config.port, () => {
  const { hospitalCidrs, trustedProxies } = config.network;
  console.log(`Hospital network CIDRs: ${hospitalCidrs.length}; trusted proxies: ${trustedProxies.length}`);
  if (hospitalCidrs.length === 0) console.warn('WARNING: HOSPITAL_NETWORK_CIDRS is empty; staff routes deny every request (fail closed).');
  console.log(`Server on http://localhost:${config.port} (${config.useMocks ? 'mocks' : 'database'})`);
});
