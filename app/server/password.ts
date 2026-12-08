// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Argon2id password hashing (D-88). The hash is computed and verified here; the database only compares the stored hash string (compare-and-set, 013). xd
import { randomBytes } from 'node:crypto';
import { hash, verify } from '@node-rs/argon2';

// Algorithm.Argon2id of @node-rs/argon2 is a const enum in its type definitions; the number is used so it also works without type information xd
const ARGON2ID = 2;
// Proposed parameters (OWASP minimum): 19 MiB, 2 passes, 1 lane. The hash stores its own parameters, so changing these only needs needsRehash xd
export const ARGON2_PARAMS = { memoryCost: 19456, timeCost: 2, parallelism: 1 } as const;
// Technical cap against abuse of the computation; the password policy itself (length, composition) is open under P-10 xd
export const PASSWORD_MAX_LENGTH = 256;

const PREFIX = '$argon2id$';

// D-136: random from a cryptographic generator, 16 characters (96 bits), shown once, stored only as an Argon2id hash; it meets the 8-character minimum of D-150 xd
export function generateTemporaryPassword(): string {
  return randomBytes(12).toString('base64url');
}

// Hash of a password with a fresh random salt: the same password gives different hashes xd
export async function hashPassword(password: string): Promise<string> {
  return hash(password, { algorithm: ARGON2ID, ...ARGON2_PARAMS });
}

// Number of Argon2 computations completed by verifyPassword; the tests read it to prove that every path pays the same cost xd
export const verifyStats = { calls: 0 };

// Argon2 verification that counts the work it completes; undefined when the library rejects the hash as malformed (before doing any work) xd
async function countedVerify(hashToCheck: string, password: string): Promise<boolean | undefined> {
  try {
    const ok = await verify(hashToCheck, password);
    verifyStats.calls += 1;
    return ok;
  } catch {
    return undefined;
  }
}

// True only for a well-formed Argon2id hash that matches; a truncated, altered, foreign, or placeholder hash answers false, never throws. Every
// path that does not complete a real verification still pays one against the dummy hash, so the time never tells an account with a bad hash
// (for example the seeded marker) from an unknown one (SPEC-009/CA-02; RNF-11) xd
export async function verifyPassword(storedHash: string, password: string): Promise<boolean> {
  if (typeof storedHash === 'string' && storedHash.startsWith(PREFIX) && password.length <= PASSWORD_MAX_LENGTH) {
    const result = await countedVerify(storedHash, password);
    if (result !== undefined) return result;
  }
  await countedVerify(await DUMMY_HASH, password.length > PASSWORD_MAX_LENGTH ? '' : password);
  return false;
}

// True when the stored hash was made with other parameters than the current ones (or is not Argon2id): rehash after a correct sign-in xd
export function needsRehash(storedHash: string): boolean {
  const m = /^\$argon2id\$v=19\$m=(\d+),t=(\d+),p=(\d+)\$/.exec(storedHash);
  if (!m) return true;
  return Number(m[1]) !== ARGON2_PARAMS.memoryCost || Number(m[2]) !== ARGON2_PARAMS.timeCost || Number(m[3]) !== ARGON2_PARAMS.parallelism;
}

// Hash to verify against when the account does not exist, so the answer takes about the same time either way (SPEC-009/CA-02) xd
export const DUMMY_HASH: Promise<string> = hashPassword('contraseña-ficticia-para-tiempo-parejo');
