// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import path from 'node:path';
import express, { type ErrorRequestHandler } from 'express';
import type { Health } from '../shared/contract.js';
import { config } from './config.js';
import { getPool } from './db.js';
import { toApiError } from './errors.js';
import { appointmentsRouter } from './routes/appointments.js';
import { catalogRouter } from './routes/catalog.js';
import { patientsRouter } from './routes/patients.js';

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

app.use('/api', catalogRouter, appointmentsRouter, patientsRouter);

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
  console.log(`Server on http://localhost:${config.port} (${config.useMocks ? 'mocks' : 'database'})`);
});
