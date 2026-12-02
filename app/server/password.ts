// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Argon2id password hashing (D-88). The hash is computed and verified here; the database only compares the stored hash string (compare-and-set, 012). xd
import { hash, verify } from '@node-rs/argon2';

// Algorithm.Argon2id of @node-rs/argon2 is a const enum in its type definitions; the number is used so it also works without type information xd
const ARGON2ID = 2;
// Proposed parameters (OWASP minimum): 19 MiB, 2 passes, 1 lane. The hash stores its own parameters, so changing these only needs needsRehash xd
export const ARGON2_PARAMS = { memoryCost: 19456, timeCost: 2, parallelism: 1 } as const;
// Technical cap against abuse of the computation; the password policy itself (length, composition) is open under P-10 xd
export const PASSWORD_MAX_LENGTH = 256;

const PREFIX = '$argon2id$';

// Hash of a password with a fresh random salt: the same password gives different hashes xd
export async function hashPassword(password: string): Promise<string> {
  return hash(password, { algorithm: ARGON2ID, ...ARGON2_PARAMS });
}

// True only for a well-formed Argon2id hash that matches; a truncated, altered, or foreign hash answers false, never throws xd
export async function verifyPassword(storedHash: string, password: string): Promise<boolean> {
  if (typeof storedHash !== 'string' || !storedHash.startsWith(PREFIX) || password.length > PASSWORD_MAX_LENGTH) return false;
  try {
    return await verify(storedHash, password);
  } catch {
    return false;
  }
}

// True when the stored hash was made with other parameters than the current ones (or is not Argon2id): rehash after a correct sign-in xd
export function needsRehash(storedHash: string): boolean {
  const m = /^\$argon2id\$v=19\$m=(\d+),t=(\d+),p=(\d+)\$/.exec(storedHash);
  if (!m) return true;
  return Number(m[1]) !== ARGON2_PARAMS.memoryCost || Number(m[2]) !== ARGON2_PARAMS.timeCost || Number(m[3]) !== ARGON2_PARAMS.parallelism;
}

// Hash to verify against when the account does not exist, so the answer takes about the same time either way (SPEC-009/CA-02) xd
export const DUMMY_HASH: Promise<string> = hashPassword('contraseña-ficticia-para-tiempo-parejo');
