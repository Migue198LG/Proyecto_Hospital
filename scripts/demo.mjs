#!/usr/bin/env node
// One-command demonstration: creates .env with random passwords when missing, then builds and starts the Docker stack. xd
// Usage: node scripts/demo.mjs [up|down|reset|stop-app|start-app]   (from app/: npm run demo, or npm run demo -- stop-app). Needs only Docker Desktop and Node. xd
// stop-app and start-app stop and start only the app container, so its sweep timer does not run before the SSMS demonstration scripts. xd
// COMPOSE_PROJECT_NAME, DB_HOST_PORT and APP_HOST_PORT in the environment or in .env change the project name and the host ports. xd
import { randomInt } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const envPath = join(root, '.env');
const cmd = process.argv[2] ?? 'up';

// Letters and digits only (no quoting problems in sqlcmd), with at least one of each class so SQL Server accepts it xd
function secret() {
  const sets = ['ABCDEFGHJKLMNPQRSTUVWXYZ', 'abcdefghijkmnopqrstuvwxyz', '23456789'];
  const all = sets.join('');
  const chars = sets.map((s) => s[randomInt(s.length)]);
  while (chars.length < 20) chars.push(all[randomInt(all.length)]);
  for (let i = chars.length - 1; i > 0; i--) { const j = randomInt(i + 1); [chars[i], chars[j]] = [chars[j], chars[i]]; }
  return chars.join('');
}

function readEnv() {
  const out = {};
  if (!existsSync(envPath)) return out;
  for (const line of readFileSync(envPath, 'utf8').split(/\r?\n/)) {
    const m = /^([A-Z_]+)=(.*)$/.exec(line);
    if (m) out[m[1]] = m[2];
  }
  return out;
}

function ensureEnv() {
  if (existsSync(envPath)) {
    const e = readEnv();
    const bad = ['MSSQL_SA_PASSWORD', 'APP_DB_PASSWORD'].filter((k) => !e[k] || e[k].startsWith('<'));
    if (bad.length) { console.error(`.env still has placeholders for ${bad.join(', ')}. Set them or delete .env so it is generated.`); process.exit(1); }
    return;
  }
  const example = readFileSync(join(root, '.env.example'), 'utf8')
    .replace('<set-a-strong-sa-password>', secret())
    .replace('<set-a-strong-app-password>', secret());
  writeFileSync(envPath, example, { mode: 0o600 });
  console.log('Created .env with random database passwords (kept out of Git; not printed).');
}

function compose(args) {
  const r = spawnSync('docker', ['compose', ...args], { cwd: root, stdio: 'inherit' });
  if (r.error) { console.error('Docker is not available: install and start Docker Desktop.'); process.exit(1); }
  if (r.status !== 0) {
    // Show why the one-shot setup stopped (for example an interrupted build: run npm run demo:reset) xd
    if (args[0] === 'up') {
      const l = spawnSync('docker', ['compose', 'logs', '--no-log-prefix', 'db-init'], { cwd: root, encoding: 'utf8' });
      const errs = (l.stdout ?? '').split(/\r?\n/).filter((x) => /ERROR|failed/i.test(x));
      if (errs.length) console.error(errs.slice(-3).join('\n'));
    }
    process.exit(r.status ?? 1);
  }
}

if (cmd === 'down') compose(['down']);
else if (cmd === 'reset') { ensureEnv(); compose(['down', '-v']); compose(['up', '-d', '--build', '--wait']); }
else if (cmd === 'stop-app') compose(['stop', 'app']);
else if (cmd === 'start-app') compose(['start', 'app']);
else if (cmd === 'up') { ensureEnv(); compose(['up', '-d', '--build', '--wait']); }
else { console.error('Usage: node scripts/demo.mjs [up|down|reset|stop-app|start-app]'); process.exit(1); }

if (cmd !== 'down' && cmd !== 'stop-app' && cmd !== 'start-app') {
  const e = { ...readEnv(), ...Object.fromEntries(['APP_HOST_PORT'].filter((k) => process.env[k]).map((k) => [k, process.env[k]])) };
  const port = e.APP_HOST_PORT ?? '3000';
  console.log(`\nHospital demo ready: http://localhost:${port}\nHealth check: http://localhost:${port}/api/health\nDemo accounts and password: app/README.md, section "Demo accounts".`);
}
