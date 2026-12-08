#!/usr/bin/env node
// Database reload for the presenter's laptop without Docker (D-146): runs the same .sql files as scripts/demo.mjs, in the same order, with the mssql driver of app/. xd
// Usage (from app/): npm run demo:local-reset [-- --ssms]   rebuilds Hospital from espanol/DB and prepares the demonstration data xd
//                    npm run demo:escenarios                 only prepares the scenarios again (can be repeated) xd
// Direct: node scripts/demo-db.mjs reset [--ssms] [--yes] [--env <file>] | node scripts/demo-db.mjs escenarios [--env <file>] xd
// reset DROPS Hospital on the server it resolves: it prints the server, the port and where each value came from (environment or the .env file), and asks to type RESET
// on a terminal, or needs --yes when there is none (a shell variable left over from another session must never wipe a shared server unnoticed) xd
// Needs `npm ci` in app/ (the laptop already needs it to run the server). Reads DB_SERVER, DB_PORT, DB_NAME (must be Hospital), DB_PASSWORD, PORT and
// DB_TRUST_SERVER_CERTIFICATE from app/.env, and the administrator from DB_ADMIN_USER and DB_ADMIN_PASSWORD (environment or app/.env), or asks for it without echo. xd
// It never prints or stores a password; it refuses to run while the app answers /api/health, because the sweep timer of the app would consume the scenarios. xd
import { createRequire } from 'node:module';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import readline from 'node:readline';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const dbDir = join(root, 'espanol', 'DB');
const pruebas = join(dbDir, 'pruebas');
const args = process.argv.slice(2);
const cmd = args[0];
const ssms = args.includes('--ssms');
const assumeYes = args.includes('--yes');
const envIdx = args.indexOf('--env');
const envPath = envIdx >= 0 && args[envIdx + 1] ? args[envIdx + 1] : join(root, 'app', '.env');

function fail(message) { console.error(message); process.exit(1); }

if (cmd !== 'reset' && cmd !== 'escenarios') fail('Uso: node scripts/demo-db.mjs reset [--ssms] [--yes] | escenarios   (desde app/: npm run demo:local-reset, npm run demo:escenarios)');

// mssql lives in app/node_modules; from scripts/ it does not resolve, so it is loaded relative to app/package.json xd
let sql;
try {
  sql = createRequire(new URL('../app/package.json', import.meta.url))('mssql');
} catch (e) {
  if (e && (e.code === 'MODULE_NOT_FOUND' || e.code === 'ERR_MODULE_NOT_FOUND')) fail('No se encontró el paquete mssql: corre `npm ci` en app/ y vuelve a intentar.');
  throw e;
}

function readEnvFile(path) {
  const out = {};
  if (!existsSync(path)) return out;
  for (const line of readFileSync(path, 'utf8').split(/\r?\n/)) {
    const m = /^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$/.exec(line);
    if (!m || line.trimStart().startsWith('#')) continue;
    let v = m[2];
    if ((v.startsWith('"') && v.endsWith('"')) || (v.startsWith("'") && v.endsWith("'"))) v = v.slice(1, -1);
    out[m[1]] = v;
  }
  return out;
}

// Asks on the terminal; with hidden = true nothing typed is echoed. Fails when there is no terminal to ask on xd
function ask(question, hidden) {
  return new Promise((resolve, reject) => {
    if (!process.stdin.isTTY) { reject(new Error('Faltan DB_ADMIN_USER o DB_ADMIN_PASSWORD y no hay terminal para pedirlos.')); return; }
    const rl = readline.createInterface({ input: process.stdin, output: process.stdout, terminal: true });
    let muted = false;
    const write = rl._writeToOutput.bind(rl);
    rl._writeToOutput = (s) => { if (!muted) write(s); };
    rl.question(question, (answer) => { rl.close(); if (hidden) process.stdout.write('\n'); resolve(answer); });
    muted = hidden;
  });
}

// Splits a script into batches at the lines that only say GO, ignoring GO inside block comments xd
function splitBatches(text) {
  const batches = [];
  let cur = [];
  let inBlock = false;
  for (const line of text.replace(/^﻿/, '').split(/\r?\n/)) {
    if (!inBlock && /^\s*GO(\s+\d+)?\s*(--.*)?$/i.test(line)) { batches.push(cur.join('\n')); cur = []; continue; }
    cur.push(line);
    // Block comment state after this line (a line comment hides what follows it) xd
    let i = 0;
    while (i < line.length) {
      if (inBlock) { const j = line.indexOf('*/', i); if (j < 0) break; inBlock = false; i = j + 2; }
      else {
        const b = line.indexOf('/*', i);
        const l = line.indexOf('--', i);
        if (l >= 0 && (b < 0 || l < b)) break;
        if (b < 0) break;
        inBlock = true; i = b + 2;
      }
    }
  }
  batches.push(cur.join('\n'));
  return batches.filter((b) => b.trim() !== '');
}

function readSql(file) {
  const text = readFileSync(file, 'utf8');
  // A file that is only a placeholder of the cloud drive (empty read) must not run as an empty script xd
  if (text.trim() === '') fail(`El archivo ${file} está vacío o aún no se descarga de la nube; ábrelo y vuelve a intentar.`);
  return text;
}

// Runs a file batch by batch on the single connection; stops at the first error like sqlcmd -b xd
async function runFile(pool, file, { quiet = false, collect = null } = {}) {
  const batches = splitBatches(readSql(file));
  const name = file.slice(root.length + 1);
  for (let n = 0; n < batches.length; n++) {
    const req = pool.request();
    req.on('info', (info) => { if (!quiet) console.log(info.message); });
    try {
      const res = await req.batch(batches[n]);
      if (collect) for (const rs of res.recordsets ?? []) collect.push(rs);
    } catch (e) {
      const line = e.lineNumber ? `, línea ${e.lineNumber}` : '';
      fail(`Error de SQL Server ${e.number ?? ''} en ${name}, lote ${n + 1}${line}: ${e.message}`);
    }
    if (quiet && batches.length > 100 && (n + 1) % 200 === 0) console.log(`  ${name}: ${n + 1} de ${batches.length} lotes`);
  }
}

function printScenarios(recordsets) {
  const rs = recordsets.filter((r) => r.length && 'escenario' in r[0]).pop();
  if (!rs) return;
  const cols = ['escenario', 'folio', 'paciente', 'estado', 'inicio_local', 'via', 'acceso_paciente', 'acceso_medico'];
  const rows = rs.map((r) => cols.map((c) => String(r[c] ?? '')));
  const widths = cols.map((c, i) => Math.min(48, Math.max(c.length, ...rows.map((r) => r[i].length))));
  const fmt = (r) => r.map((v, i) => v.slice(0, widths[i]).padEnd(widths[i])).join('  ');
  console.log('\n' + fmt(cols));
  console.log(widths.map((w) => '-'.repeat(w)).join('  '));
  for (const r of rows) console.log(fmt(r));
  console.log('\nLas cuentas "Demo ... Escenario" inician sesión con la contraseña pública de demostración (app/README.md, "Demo accounts").');
}

const fileEnv = readEnvFile(envPath);
const env = { ...fileEnv };
const origin = {}; // where each value came from, to print it before a destructive reset xd
for (const k of ['DB_SERVER', 'DB_PORT', 'DB_NAME', 'DB_PASSWORD', 'PORT', 'DB_TRUST_SERVER_CERTIFICATE', 'DB_ADMIN_USER', 'DB_ADMIN_PASSWORD']) {
  if (process.env[k]) { env[k] = process.env[k]; origin[k] = 'entorno'; } else if (fileEnv[k]) origin[k] = envPath; else origin[k] = 'valor por omisión';
}
if (!existsSync(envPath)) fail(`No existe ${envPath}: copia app/.env.example a app/.env y llena DB_PASSWORD.`);
if ((env.DB_NAME ?? '') !== 'Hospital') fail(`DB_NAME debe ser Hospital (es "${env.DB_NAME ?? ''}"): los scripts de demostración usan esa base y este comando no toca otra.`);
const server = env.DB_SERVER || 'localhost';
const port = Number(env.DB_PORT || 1433);
const appPort = env.PORT || '3000';

// The app must be stopped: its timer runs the sweeps every 60 s and would consume the scenarios xd
try {
  await fetch(`http://localhost:${appPort}/api/health`, { signal: AbortSignal.timeout(2500) });
  fail(`El servidor de la aplicación responde en el puerto ${appPort} (/api/health): deténlo antes (su barrido consumiría los escenarios) y vuelve a intentar.`);
} catch (e) {
  if (e && e.name !== 'TypeError' && e.name !== 'TimeoutError' && e.name !== 'AbortError') throw e;
}

let adminUser = env.DB_ADMIN_USER;
let adminPassword = env.DB_ADMIN_PASSWORD;
try {
  if (!adminUser) adminUser = (await ask('Administrador de SQL Server [sa]: ', false)).trim() || 'sa';
  if (!adminPassword) adminPassword = await ask(`Contraseña de ${adminUser} (no se muestra): `, true);
} catch (e) { fail(e.message); }
if (!adminPassword) fail('La contraseña del administrador está vacía.');

if (cmd === 'reset') {
  console.log('Se va a ELIMINAR la base Hospital y a reconstruirla en:');
  console.log(`  servidor: ${server} (${origin.DB_SERVER})`);
  console.log(`  puerto:   ${port} (${origin.DB_PORT})`);
  console.log(`  base:     ${env.DB_NAME} (${origin.DB_NAME})`);
  console.log(`  administrador: ${adminUser} (${origin.DB_ADMIN_USER === 'valor por omisión' ? 'escrito o sa' : origin.DB_ADMIN_USER})`);
  if (!assumeYes) {
    let answer = '';
    try { answer = (await ask('Escribe RESET para continuar: ', false)).trim(); } catch { fail('Sin terminal para confirmar: repite con --yes si el destino de arriba es el correcto.'); }
    if (answer !== 'RESET') fail('No se confirmó; no se tocó nada.');
  }
}

const pool = new sql.ConnectionPool({
  server, port, user: adminUser, password: adminPassword, database: 'master',
  options: { encrypt: true, trustServerCertificate: (env.DB_TRUST_SERVER_CERTIFICATE ?? 'true') !== 'false' },
  pool: { min: 1, max: 1 }, requestTimeout: 900000, connectionTimeout: 20000,
});
try { await pool.connect(); } catch (e) { fail(`No se pudo conectar a ${server}:${port} como ${adminUser}: ${e.message}`); }

const collected = [];
try {
  if (cmd === 'reset') {
    if (!env.DB_PASSWORD) fail('Falta DB_PASSWORD en app/.env (la contraseña del login app_hospital).');
    console.log(`Se elimina y se vuelve a construir la base Hospital de ${server}:${port}.`);
    await runFile(pool, join(dbDir, '000_reiniciar_base.sql'));
    console.log('Construyendo Hospital desde hospital_completo.sql ...');
    await runFile(pool, join(dbDir, 'hospital_completo.sql'), { quiet: true });
    // The login password goes in a bound parameter, quoted by the server; it is never printed xd
    try {
      await pool.request().input('p', sql.NVarChar(256), env.DB_PASSWORD).query(
        "DECLARE @s nvarchar(max) = N'ALTER LOGIN app_hospital WITH PASSWORD = N''' + REPLACE(@p, N'''', N'''''') + N'''; '; EXEC (@s);");
    } catch (e) { fail(`No se pudo fijar la contraseña del login app_hospital (error ${e.number ?? ''}): ${e.message}`); }
    console.log('Login app_hospital listo.');
    // Recipes first: they reserve past hours of the doctor; then the scenarios and the arrivals xd
    await runFile(pool, join(pruebas, 'preparar_demo_recetas.sql'));
    await runFile(pool, join(pruebas, 'preparar_escenarios_demo.sql'), { collect: collected });
    await runFile(pool, join(pruebas, 'preparar_demo_llegadas.sql'));
  } else {
    await runFile(pool, join(pruebas, 'preparar_escenarios_demo.sql'), { collect: collected });
  }
} finally {
  await pool.close();
}
printScenarios(collected);
if (cmd === 'reset' && ssms) {
  console.log('\nGuiones de SSMS (espanol/DB/pruebas/demo_ssms/README.md): con el servidor detenido corre 01 a 06, luego 07 a 10; enciende el servidor para 09 y para la receta de G.');
}
console.log(cmd === 'reset' ? '\nBase reconstruida y preparada.' : '\nEscenarios preparados.');
