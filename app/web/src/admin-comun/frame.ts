// Owner: team front-admin (UI-A02, UI-A06, UI-A09). Other teams change this file only through a reviewed PR.
// The administrator's menu on the shared staff frame. The catalogs (UI-A03–UI-A05, UI-A07) have no API routes yet, and the review section (UI-A08) was withdrawn by D-119.
import { mountStaffFrame, type Frame } from '../ui/staff-frame.js';

export type { Frame };
export type PageId = 'recepcionistas' | 'bitacoras' | 'expedientes' | 'ticket';

const PAGES: [PageId, string, string][] = [
  ['recepcionistas', 'Recepcionistas', '/admin-recepcionistas.html'],
  ['bitacoras', 'Bitácoras', '/admin-bitacoras.html'],
  ['expedientes', 'Expedientes del hospital', '/admin-expedientes.html'],
  ['ticket', 'Ticket del paciente', '/admin-ticket.html'],
];

export const mountFrame = (current: PageId): Promise<Frame | undefined> =>
  mountStaffFrame({ role: 'administrator', area: 'Administración', menuLabel: 'Menú de administración', pages: PAGES, current });
