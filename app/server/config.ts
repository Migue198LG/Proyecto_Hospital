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

// USE_MOCKS must be exactly true or false (unset means true); anything else stops startup xd
export function parseUseMocks(raw: string | undefined): boolean {
  if (raw === undefined || raw.trim() === '') return true;
  const v = raw.trim().toLowerCase();
  if (v === 'true') return true;
  if (v === 'false') return false;
  throw new Error(`Invalid USE_MOCKS="${raw}": use "true" or "false".`);
}

// Provisional until login exists (plan Q-1): the receptionist account that registers arrivals; format REC-00000 xd
export function parseReceptionistLogin(raw: string | undefined): string {
  const v = (raw ?? 'REC-00001').trim();
  if (!/^REC-\d{5}$/.test(v)) throw new Error(`Invalid DEMO_RECEPTIONIST_LOGIN="${v}": expected REC- followed by 5 digits.`);
  return v;
}

// Provisional until login exists (D-87): the doctor account that requests cancellations; format DOC-AAA-00000 xd
export function parseDoctorLogin(raw: string | undefined): string {
  const v = (raw ?? 'DOC-PED-00039').trim();
  if (!/^DOC-[A-Z]{3}-\d{5}$/.test(v)) throw new Error(`Invalid DEMO_DOCTOR_LOGIN="${v}": expected DOC-, three capital letters, a dash and 5 digits.`);
  return v;
}

// Simulated refund delay in minutes (D-38; SPEC-013 open question 2): integer 1-1440, default 5; invalid stops startup xd
export function parseRefundDelay(raw: string | undefined): number {
  if (raw === undefined || raw.trim() === '') return 5;
  const v = raw.trim();
  const n = /^\d{1,4}$/.test(v) ? Number(v) : NaN;
  if (!Number.isInteger(n) || n < 1 || n > 1440) throw new Error(`Invalid REFUND_SIMULATED_DELAY_MINUTES="${v}": expected an integer from 1 to 1440.`);
  return n;
}

export const config = {
  port: Number(process.env.PORT ?? 3000),
  useMocks: parseUseMocks(process.env.USE_MOCKS),
  demoActors: { receptionist: parseReceptionistLogin(process.env.DEMO_RECEPTIONIST_LOGIN), doctor: parseDoctorLogin(process.env.DEMO_DOCTOR_LOGIN) }, // provisional until login exists (plan Q-1) xd
  refundSimulatedDelayMinutes: parseRefundDelay(process.env.REFUND_SIMULATED_DELAY_MINUTES), // simulated refunds complete after this delay (D-38) xd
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
