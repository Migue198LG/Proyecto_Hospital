// Owner: team front-admin (UI-A06). Other teams change this file only through a reviewed PR.
// The service catalog change log as a table; the headers are borrowed from the canvas activity log, since the canvas has no catalog table xd
import type { CatalogChangeLogItem } from '../../../../shared/contract.js';
import { formatDate, formatTime } from '../../ui/format.js';
import { TABLE_PLAIN } from '../../ui/look-table.js';
import { cell, logRow, logTable, type Column } from './log-table.js';

// The log stores the column name in English; the screen says it in Spanish and leaves an unknown one as it came. xd
const FIELD: Record<string, string> = {
  price: 'precio', active: 'activo', name: 'nombre', description: 'descripción', online: 'venta en línea', onlineAvailable: 'venta en línea',
  scope: 'laboratorio', specialtyId: 'especialidad', specialty: 'especialidad',
};

const CATALOG_COLUMNS: Column[] = [{ head: 'Fecha y hora' }, { head: 'Movimiento' }, { head: 'Registro' }, { head: 'Actor' }, { head: 'Detalle' }];

const catalogRow = (x: CatalogChangeLogItem): HTMLTableRowElement => logRow([
  cell(formatTime(x.loggedAt), { main: true, sub: formatDate(x.loggedAt) }),
  cell(`${x.operation === 'insert' ? 'Alta' : 'Cambio'} de ${FIELD[x.field] ?? x.field}`, { main: true }),
  cell(x.entityName ?? `Servicio ${x.entityId}`),
  cell(x.actor ?? 'Sistema'),
  cell(`${x.previousValue ?? '—'} → ${x.newValue ?? '—'}`, { sub: x.reason ? `Motivo: ${x.reason}` : null }),
]);

export const catalogTable = (items: CatalogChangeLogItem[]): HTMLElement => logTable('bitacora-catalog', TABLE_PLAIN, CATALOG_COLUMNS, items.map(catalogRow));
