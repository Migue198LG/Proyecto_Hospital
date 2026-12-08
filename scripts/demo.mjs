#!/usr/bin/env node
// One-command demonstration: creates .env with random passwords when missing, then builds and starts the Docker stack. xd
// Usage: node scripts/demo.mjs [up|down|reset|stop-app|start-app|scenarios [--start-app]|recipes]   (from app/: npm run demo, or npm run demo -- stop-app). Needs only Docker Desktop and Node. xd
// stop-app and start-app stop and start only the app container, so its sweep timer does not run before the SSMS demonstration scripts. xd
// scenarios stops the app, copies espanol/DB/pruebas into the db container, runs preparar_escenarios_demo.sql with the sqlcmd of the container (the sa password is read from the container's own variable and never printed) and prints the scenario table; --start-app starts the app again. xd
// recipes runs preparar_demo_recetas.sql the same way (once: it says "ya preparado" when the Demo Recetas patients exist); reset runs it at the end. On a laptop without Docker use scripts/demo-db.mjs (D-146). xd
// COMPOSE_PROJECT_NAME, DB_HOST_PORT and APP_HOST_PORT in the environment or in .env change the project name and the host ports. xd
import { randomInt } from 'node:crypto';
import { existsSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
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

// A repository kept in a cloud drive can hold files that are not downloaded yet; docker cp fails on them. Reading each file first downloads it (up to ~20 s per file) xd
function hydrate(dir) {
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) { hydrate(path); continue; }
    for (let i = 0; i < 20; i++) {
      if (readFileSync(path).length === statSync(path).size) break;
      spawnSync('sleep', ['1']);
    }
  }
}

// Runs one of espanol/DB/pruebas/*.sql inside the db container; the sa password stays in the container's MSSQL_SA_PASSWORD xd
function sqlInContainer(file) {
  const id = spawnSync('docker', ['compose', 'ps', '-q', 'db'], { cwd: root, encoding: 'utf8' }).stdout?.trim();
  if (!id) { console.error('No hay contenedor de la base: arranca la pila con npm run demo.'); process.exit(1); }
  hydrate(join(root, 'espanol', 'DB', 'pruebas'));
  const cp = spawnSync('docker', ['cp', join(root, 'espanol', 'DB', 'pruebas') + '/.', `${id}:/tmp/pruebas`], { stdio: 'inherit' });
  if (cp.status !== 0) process.exit(cp.status ?? 1);
  const run = 'S=$(ls /opt/mssql-tools18/bin/sqlcmd /opt/mssql-tools/bin/sqlcmd 2>/dev/null | head -1); '
    + `"$S" -C -b -I -W -w 400 -d Hospital -U sa -P "$MSSQL_SA_PASSWORD" -i /tmp/pruebas/${file}`;
  const r = spawnSync('docker', ['compose', 'exec', '-T', 'db', 'bash', '-c', run], { cwd: root, stdio: 'inherit' });
  if (r.error) { console.error('Docker no está disponible: instala e inicia Docker Desktop.'); process.exit(1); }
  if (r.status !== 0) { console.error(`Falló ${file} (código ${r.status}).`); process.exit(r.status ?? 1); }
}

if (cmd === 'down') compose(['down']);
else if (cmd === 'scenarios') {
  compose(['stop', 'app']);
  sqlInContainer('preparar_escenarios_demo.sql');
  if (process.argv.includes('--start-app')) compose(['start', 'app']);
  else console.log('\nEl servidor sigue detenido (corre los guiones 01 a 06 de demo_ssms); arráncalo con npm run demo -- start-app.');
}
else if (cmd === 'recipes') sqlInContainer('preparar_demo_recetas.sql');
else if (cmd === 'reset') {
  ensureEnv(); compose(['down', '-v']); compose(['up', '-d', '--build', '--wait']);
  // The 4 demonstration prescriptions are created once, before the scenarios (they reserve past hours of the doctor) xd
  sqlInContainer('preparar_demo_recetas.sql');
  console.log('\nPara los escenarios de cancelación y estatus corre, justo antes de la demostración: npm run demo:scenarios');
}
else if (cmd === 'stop-app') compose(['stop', 'app']);
else if (cmd === 'start-app') compose(['start', 'app']);
else if (cmd === 'up') { ensureEnv(); compose(['up', '-d', '--build', '--wait']); }
else { console.error('Usage: node scripts/demo.mjs [up|down|reset|stop-app|start-app|scenarios [--start-app]|recipes]'); process.exit(1); }

if (['up', 'reset'].includes(cmd)) {
  const e = { ...readEnv(), ...Object.fromEntries(['APP_HOST_PORT'].filter((k) => process.env[k]).map((k) => [k, process.env[k]])) };
  const port = e.APP_HOST_PORT ?? '3000';
  console.log(`\nHospital demo ready: http://localhost:${port}\nHealth check: http://localhost:${port}/api/health\nDemo accounts and password: app/README.md, section "Demo accounts".`);
}
