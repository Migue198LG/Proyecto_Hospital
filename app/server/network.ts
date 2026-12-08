// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import { BlockList, isIP } from 'node:net';
import type { NextFunction, Request, RequestHandler, Response } from 'express';
import { config } from './config.js';
import { AppError } from './errors.js';

function buildList(cidrs: string[]): BlockList {
  const list = new BlockList();
  for (const c of cidrs) {
    const [addr, bits] = c.split('/') as [string, string];
    list.addSubnet(addr, Number(bits), isIP(addr) === 4 ? 'ipv4' : 'ipv6');
  }
  return list;
}

const hospital = buildList(config.network.hospitalCidrs);
const proxies = buildList(config.network.trustedProxies);

// Normalizes an address: strips IPv4-mapped IPv6 (::ffff:a.b.c.d) and zone ids; undefined if malformed xd
function normalize(raw: string | undefined): string | undefined {
  if (!raw) return undefined;
  let a = raw.trim().split('%')[0] ?? '';
  const mapped = /^::ffff:(\d{1,3}(?:\.\d{1,3}){3})$/i.exec(a);
  if (mapped) a = mapped[1]!;
  return isIP(a) ? a : undefined;
}

function inList(list: BlockList, addr: string): boolean {
  return list.check(addr, isIP(addr) === 4 ? 'ipv4' : 'ipv6');
}

// Client address: the TCP peer, or the right-most untrusted X-Forwarded-For entry when the peer is a trusted proxy.
// Never uses req.ip or Express 'trust proxy'. Returns undefined when it cannot be determined (treated as outside). xd
export function clientAddress(req: Request): string | undefined {
  let addr = normalize(req.socket.remoteAddress);
  if (!addr || !inList(proxies, addr)) return addr;
  const header = req.headers['x-forwarded-for'];
  const entries = (Array.isArray(header) ? header.join(',') : header ?? '').split(',');
  for (let i = entries.length - 1; i >= 0; i--) {
    const e = normalize(entries[i]);
    if (!e) return undefined; // malformed entry: treat as outside xd
    addr = e;
    if (!inList(proxies, e)) return e;
  }
  return addr;
}

// True when the client address is inside HOSPITAL_NETWORK_CIDRS; an unknown or malformed address counts as outside (D-41) xd
export function isInsideHospitalNetwork(req: Request): boolean {
  const addr = clientAddress(req);
  return addr !== undefined && inList(hospital, addr);
}

// Rejects any request whose client address is outside HOSPITAL_NETWORK_CIDRS, before any data is read (D-41). Mounted on all of /api/staff, with no
// exception for any role or route (D-122; D-134) xd
export const requireHospitalNetwork: RequestHandler = (req: Request, _res: Response, next: NextFunction) => {
  if (!isInsideHospitalNetwork(req)) return next(new AppError('OUTSIDE_HOSPITAL_NETWORK'));
  next();
};

// The role check (session, then role) lives in auth.ts: requireStaffRole. Network position complements it, never replaces it (D-41) xd
