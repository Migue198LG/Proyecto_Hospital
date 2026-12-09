// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// The staff table of one kind: accounts, or technicians with their laboratory.
import { button, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { emptyLine } from '../../ui/list-row.js';
import { COUNT, SECTION, SECTION_TITLE } from '../../ui/look-list.js';
import { TABLE_PLAIN, TABLE_SCROLL, TH } from '../../ui/look-table.js';
import { state } from '../state.js';
import { staffRows, type RowActions } from './staff-row.js';

export interface TableActions extends Omit<RowActions, 'onStart'> {
  onStart: (employeeId: number, active: boolean) => void;
  onRetry: () => void;
}

const COLS = 4;

function body(a: TableActions, id: string, tech: boolean): HTMLElement {
  if (state.status === 'loading') return message('loading', 'Cargando al personal…');
  if (state.status === 'failed') return el('div', { class: 'flex flex-col gap-3.5' }, [message('error', state.error), button('Reintentar', a.onRetry)]);
  if (!state.items.length) return emptyLine('No hay personal registrado de este tipo.', 'search');
  const heads = tech ? ['Nombre', 'Laboratorio', 'Estado'] : ['Nombre', 'Identificador institucional', 'Estado'];
  const head = el('tr', {}, [
    ...heads.map((h) => el('th', { class: TH, text: h, attrs: { scope: 'col' } })),
    el('th', { class: TH, attrs: { scope: 'col' } }, [el('span', { class: 'sr-only', text: 'Acciones' })]),
  ]);
  const rows = state.items.flatMap((x) => {
    const c = state.change?.employeeId === x.employeeId ? state.change : undefined;
    return staffRows(x, c, { ...a, onStart: () => a.onStart(x.employeeId, !x.active) }, COLS, tech);
  });
  const table = el('table', { class: TABLE_PLAIN }, [el('thead', {}, [head]), el('tbody', {}, rows)]);
  const scroll = el('div', { class: TABLE_SCROLL, attrs: { role: 'region', tabindex: '0', 'aria-labelledby': id } }, [table]);
  if (!tech) return scroll;
  // The technicians' count, as the canvas counts them; the accounts' count needs a total the API does not send xd
  const n = state.items.length;
  return el('div', { class: 'flex flex-col gap-3.5' }, [el('p', { class: COUNT, text: n === 1 ? '1 técnico' : `${n} técnicos` }), scroll]);
}

export function staffSection(a: TableActions): HTMLElement {
  const tech = state.kind === 'technician';
  const id = tech ? 't-tec' : 't-cuentas';
  const title = tech ? 'Técnicos' : 'Cuentas del personal';
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': id } }, [
    el('h2', { class: SECTION_TITLE, text: title, attrs: { id } }),
    body(a, id, tech),
  ]);
}
