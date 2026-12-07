// Owner: team front-caja (UI-K01–UI-K06). Other teams change this file only through a reviewed PR.
// The cashier's menu on the shared staff frame; consultation payments and refunds are online and never appear here (D-04).
import { mountStaffFrame, type Frame } from '../ui/staff-frame.js';

export type { Frame };
export type PageId = 'venta' | 'recibos' | 'inventario';

const PAGES: [PageId, string, string][] = [
  ['venta', 'Venta', '/caja-venta.html'],
  ['recibos', 'Recibos', '/caja-recibos.html'],
  ['inventario', 'Existencias', '/caja-inventario.html'],
];

export const mountFrame = (current: PageId): Promise<Frame | undefined> =>
  mountStaffFrame({ role: 'cashier', area: 'Caja', menuLabel: 'Menú de caja', pages: PAGES, current });
