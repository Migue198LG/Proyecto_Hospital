// Owner: team front-paciente (UI-P06). Other teams change this file only through a reviewed PR.
// «Reembolso» and «Al cancelar»: the refund bands the server computed and what canceling changes.
import type { CancellationPreview } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDateTime, formatMoney } from '../../ui/format.js';
import { lowerFirst } from '../../paciente-comun/texts.js';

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
  const bands = p.bands.map((b) => el('li', { class: `flex justify-between gap-4 border-b border-line-soft px-2 py-2 ${b.isCurrent ? 'bg-mint-bg' : ''}` }, [
    el('span', {}, [
      el('span', { class: 'block font-medium', text: NAMES[b.percent] ?? `${b.percent}%` }),
      el('span', { class: 'block text-sm text-ink-soft', text: bandWhen(b) }),
      ...(b.isCurrent ? [el('span', { class: 'block text-sm font-medium text-mint', text: 'Su caso: ahora' })] : []),
    ]),
    el('span', { class: 'font-semibold', text: `${b.percent}%` }),
  ]));
  return el('section', { class: 'flex flex-col gap-2' }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Reembolso' }),
    el('p', { class: 'flex justify-between gap-4' }, [
      el('span', { text: p.refundable ? 'Reembolso estimado' : 'Reembolso' }),
      el('strong', { text: p.refundable ? `${formatMoney(p.estimatedRefund)} (${p.currentPercent}%)` : 'No aplica' }),
    ]),
    el('p', { text }),
    el('ul', { attrs: { 'aria-label': 'Plazos de reembolso de consultas' } }, bands),
  ]);
}

export function consequences(p: CancellationPreview, free: boolean): HTMLElement {
  const second = free ? 'No hay reembolso: esta cita no tenía costo, y pierde la cita sin costo. No tiene que ir a caja.'
    : !p.refundable ? 'No hay reembolso: la cita no está pagada. No tiene que ir a caja.'
      : p.currentPercent > 0 ? 'El reembolso se procesa en línea y lo sigue en «Seguimiento de reembolsos». No tiene que ir a caja.'
        : 'No hay reembolso (0%). No tiene que ir a caja.';
  return el('section', { class: 'flex flex-col gap-2' }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Al cancelar' }),
    el('ul', { class: 'list-disc pl-6' }, [
      'La cita queda «Cancelada por el paciente» y su horario se libera.',
      second,
      'La cancelación no se deshace. Si quiere otra fecha, agende una cita nueva aparte.',
    ].map((t) => el('li', { text: t }))),
  ]);
}
