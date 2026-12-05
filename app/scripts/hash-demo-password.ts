// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Prints the Argon2id hash (D-88) of a demo password so a seeded account can be given a real hash; it never prints the password.
// Usage (from app/): DEMO_PASSWORD='...' npx tsx scripts/hash-demo-password.ts    or    printf '%s' '...' | npx tsx scripts/hash-demo-password.ts
// The seeds still carry the marker 'demo-hash-no-valido' (007_datos_prueba.sql); this script is how a developer replaces it in a scratch copy:
//   UPDATE dbo.cuenta_usuario SET hash_contrasena = '<printed hash>' WHERE identificador_institucional = 'REC-00001';
// Choosing the demo password and editing the seeds is open (SPEC-009, seed hashes proposal) and is not done by this script. xd
import { hashPassword, PASSWORD_MAX_LENGTH } from '../server/password.js';

async function readStdin(): Promise<string> {
  const chunks: Buffer[] = [];
  for await (const c of process.stdin) chunks.push(c as Buffer);
  return Buffer.concat(chunks).toString('utf8').replace(/\r?\n$/, '');
}

const password = process.env.DEMO_PASSWORD ?? (process.stdin.isTTY ? '' : await readStdin());
if (password.length === 0 || password.length > PASSWORD_MAX_LENGTH) {
  console.error('Give the password in DEMO_PASSWORD or on the standard input (1 to 256 characters).');
  process.exit(1);
}
console.log(await hashPassword(password));
