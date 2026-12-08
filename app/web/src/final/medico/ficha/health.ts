// Owner: team front-medico (UI-D02, UI-D03). Other teams change this file only through a reviewed PR. xd
// Allergies, conditions, height and weight of the patient's record, read-only: each with its source and date; the most recent measurement is the
// current one and the earlier ones stay visible (D-46; D-61). A withdrawn allergy or condition is shown as withdrawn, never hidden. xd
import type { DoctorPatientFile } from '../../../../../shared/contract.js';
import { el } from '../../../ui/dom.js';
import { formatDateTime } from '../../../ui/format.js';

type Fact = DoctorPatientFile['health'][number];

const sourceLine = (f: Fact): string => `${f.active ? '' : 'Retirada. '}${f.source}; ${formatDateTime(f.recordedAt)}`;

function factItem(f: Fact): HTMLElement {
  return el('li', { class: f.active ? '' : 'text-ink-soft' }, [
    el('p', { class: 'font-medium', text: f.description }),
    el('p', { class: 'text-sm text-ink-soft', text: sourceLine(f) }),
  ]);
}

function group(title: string, id: string, facts: Fact[], empty: string): HTMLElement {
  const body = facts.length
    ? el('ul', { class: 'mt-2 flex flex-col gap-3' }, facts.map(factItem))
    : el('p', { class: 'mt-2 text-ink-soft', text: empty });
  return el('div', { attrs: { 'aria-labelledby': id } }, [el('h3', { class: 'font-semibold', text: title, attrs: { id } }), body]);
}

function measurements(facts: Fact[]): HTMLElement {
  const id = 'h-medidas';
  const [current, ...earlier] = facts;
  const parts: Node[] = [el('h3', { class: 'font-semibold', text: 'Estatura y peso', attrs: { id } })];
  if (!current) {
    parts.push(el('p', { class: 'mt-2 text-ink-soft', text: 'Sin estatura ni peso registrados.' }));
  } else {
    parts.push(el('ul', { class: 'mt-2' }, [factItem(current)]));
    if (earlier.length) {
      parts.push(el('details', { class: 'mt-2' }, [
        el('summary', { class: 'cursor-pointer text-mint underline underline-offset-4', text: `Valores anteriores (${earlier.length})` }),
        el('ul', { class: 'mt-2 flex flex-col gap-3' }, earlier.map(factItem)),
      ]));
    }
  }
  return el('div', { attrs: { 'aria-labelledby': id } }, parts);
}

/** The health section of the record; the facts arrive newest first. xd */
export function healthSection(file: DoctorPatientFile): HTMLElement {
  const of = (kind: Fact['kind']): Fact[] => file.health.filter((f) => f.kind === kind);
  return el('section', { class: 'mt-8', attrs: { 'aria-labelledby': 'h-salud' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Salud', attrs: { id: 'h-salud' } }),
    el('p', { class: 'text-ink-soft', text: `Tipo de sangre: ${file.header.bloodType ?? 'sin registrar'}.` }),
    el('div', { class: 'mt-4 grid gap-6 sm:grid-cols-3' }, [
      group('Alergias', 'h-alergias', of('allergy'), 'Sin alergias registradas.'),
      group('Padecimientos', 'h-padecimientos', of('condition'), 'Sin padecimientos registrados.'),
      measurements(of('measurement')),
    ]),
  ]);
}
