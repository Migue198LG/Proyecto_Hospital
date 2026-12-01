// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import 'dotenv/config';
import { isIP } from 'node:net';

// Parses a comma-separated CIDR list; a bare address means /32 or /128; invalid entries stop startup xd
export function parseCidrs(name: string, raw: string | undefined): string[] {
  const out: string[] = [];
  for (const part of (raw ?? '').split(',').map((s) => s.trim()).filter(Boolean)) {
    const [addr, bits, extra] = part.split('/');
    const family = isIP(addr ?? '');
    const max = family === 4 ? 32 : 128;
    const n = bits === undefined ? max : /^\d{1,3}$/.test(bits) ? Number(bits) : NaN;
    if (!family || extra !== undefined || !Number.isInteger(n) || n < 0 || n > max) {
      throw new Error(`Invalid entry "${part}" in ${name}: expected an IPv4/IPv6 address or CIDR such as 192.168.50.0/24.`);
    }
    out.push(`${addr}/${n}`);
  }
  return out;
}

export const config = {
  port: Number(process.env.PORT ?? 3000),
  useMocks: process.env.USE_MOCKS !== 'false',
  network: {
    hospitalCidrs: parseCidrs('HOSPITAL_NETWORK_CIDRS', process.env.HOSPITAL_NETWORK_CIDRS),
    trustedProxies: parseCidrs('TRUSTED_PROXIES', process.env.TRUSTED_PROXIES),
  },
  db: {
    server: process.env.DB_SERVER ?? 'localhost',
    port: Number(process.env.DB_PORT ?? 1433),
    database: process.env.DB_NAME ?? 'Hospital',
    user: process.env.DB_USER ?? '',
    password: process.env.DB_PASSWORD ?? '',
    trustServerCertificate: process.env.DB_TRUST_SERVER_CERTIFICATE !== 'false',
  },
};
