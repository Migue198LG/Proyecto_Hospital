// Owner: team front-paciente (UI-P06). Other teams change this file only through a reviewed PR.
// «Reembolso» and «Al cancelar»: the refund bands the server computed and what canceling changes.
import type { CancellationPreview } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDateTime, formatMoney } from '../../ui/format.js';
import { SECTION } from '../../ui/look-list.js';
import { SECTION_TITLE } from '../../paciente-comun/look.js';
import { lowerFirst } from '../../paciente-comun/texts.js';

// A deadline row: the current one has a light mint fill. Whole strings. xd
const BAND = 'grid grid-cols-[minmax(0,1fr)_auto] items-center gap-x-5 gap-y-1 border-b border-line-soft p-3';
const BAND_NOW = 'grid grid-cols-[minmax(0,1fr)_auto] items-center gap-x-5 gap-y-1 border-b border-line-soft bg-mint-bg p-3';

const NAMES: Record<number, string> = { 100: '48 horas o más antes del inicio', 50: 'De 24 a menos de 48 horas antes', 0: 'Menos de 24 horas antes' };

function bandWhen(b: CancellationPreview['bands'][number]): string {
  if (!b.fromAt) return `Hasta el ${lowerFirst(formatDateTime(b.toAt))}`;
  return b.percent === 0 ? `Después del ${lowerFirst(formatDateTime(b.fromAt))}` : `Del ${lowerFirst(formatDateTime(b.fromAt))}, al ${lowerFirst(formatDateTime(b.toAt))}`;
}

export function refundSection(p: CancellationPreview): HTMLElement {
  const hours = Math.floor((Date.parse(p.startAt) - Date.now()) / 3_600_000);
  const text = !p.refundable
    ? 'La cita aún no está pagada: al cancelarla no hay pago que reembolsar. Si la paga y la cancela después, se aplican estos plazos.'
    : p.currentPercent === 100 ? 'Faltan más de 48 horas para el inicio.'
      : p.currentPercent === 50 ? `Faltan ${hours} horas para el inicio: de 24 a menos de 48 horas antes corresponde la mitad.`
        : `Faltan ${hours} horas para el inicio: con menos de 24 horas no hay reembolso.`;
  const bands = p.bands.map((b) => el('li', { class: b.isCurrent ? BAND_NOW : BAND }, [
    el('span', {}, [
      el('span', { class: 'block font-medium', text: NAMES[b.percent] ?? `${b.percent}%` }),
      el('span', { class: 'block text-base text-ink-soft', text: bandWhen(b) }),
      ...(b.isCurrent ? [el('span', { class: 'block text-sm font-semibold text-ink', text: 'Su caso: ahora' })] : []),
    ]),
    el('span', { class: 'text-lg font-semibold whitespace-nowrap', text: `${b.percent}%` }),
  ]));
  return el('section', { class: SECTION }, [
    el('h2', { class: SECTION_TITLE, text: 'Reembolso' }),
    el('p', { class: 'flex flex-wrap items-baseline gap-x-4 gap-y-1' }, [
      el('span', { class: 'text-base text-ink-soft', text: p.refundable ? 'Reembolso estimado' : 'Reembolso' }),
      el('strong', { class: 'text-xl font-semibold', text: p.refundable ? `${formatMoney(p.estimatedRefund)} (${p.currentPercent}%)` : 'No aplica' }),
    ]),
    el('p', { class: 'max-w-[70ch]', text }),
    el('ul', { class: 'max-w-180', attrs: { 'aria-label': 'Plazos de reembolso de consultas' } }, bands),
  ]);
}

export function consequences(p: CancellationPreview, free: boolean): HTMLElement {
  const second = free ? 'No hay reembolso: esta cita no tenía costo, y pierde la cita sin costo. No tiene que ir a caja.'
    : !p.refundable ? 'No hay reembolso: la cita no está pagada. No tiene que ir a caja.'
      : p.currentPercent > 0 ? 'El reembolso se procesa en línea y lo sigue en «Seguimiento de reembolsos». No tiene que ir a caja.'
        : 'No hay reembolso (0%). No tiene que ir a caja.';
  return el('section', { class: SECTION }, [
    el('h2', { class: SECTION_TITLE, text: 'Al cancelar' }),
    el('ul', { class: 'flex max-w-[70ch] list-disc flex-col gap-1.5 pl-5' }, [
      'La cita queda «Cancelada por el paciente» y su horario se libera.',
      second,
      'La cancelación no se deshace. Si quiere otra fecha, agende una cita nueva aparte.',
    ].map((t) => el('li', { text: t }))),
  ]);
}
