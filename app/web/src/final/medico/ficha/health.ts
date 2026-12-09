// Owner: team front-medico (UI-D02, UI-D03). Other teams change this file only through a reviewed PR. xd
// Allergies, conditions, height and weight of the patient's record, read-only: each with its source and date. The current height and the current weight
// are the newest value of EACH attribute, because a row may hold only one of them; the earlier values stay visible (D-46; D-61). A withdrawn allergy or
// condition is shown as withdrawn, never hidden. xd
import type { DoctorPatientFile } from '../../../../../shared/contract.js';
import { el } from '../../../ui/dom.js';
import { formatDateTime } from '../../../ui/format.js';
import { emptyLine, listRow } from '../../../ui/list-row.js';
import { MORE_SUMMARY } from '../../../ui/look-form.js';
import { INLINE_TITLE, ROWS, SECTION, SECTION_TITLE, statusChip } from '../../../ui/look-list.js';

type Fact = DoctorPatientFile['health'][number];

const HEIGHT = /(?:talla|estatura)\s+([\d.]+)\s*cm/i;
const WEIGHT = /peso\s+([\d.]+)\s*kg/i;

const sourceLine = (f: Fact): string => `${f.source}; ${formatDateTime(f.recordedAt)}`;
const factRow = (f: Fact, name = f.description): HTMLElement => listRow(name, [sourceLine(f)], f.active ? [] : [statusChip('Retirada', 'soft')]);

function group(title: string, id: string, facts: Fact[], empty: string): HTMLElement {
  return el('div', { class: 'flex flex-col gap-1', attrs: { 'aria-labelledby': id, role: 'group' } }, [
    el('h3', { class: INLINE_TITLE, text: title, attrs: { id } }),
    facts.length ? el('ul', { class: ROWS }, facts.map((f) => factRow(f))) : emptyLine(empty),
  ]);
}

/** The newest fact that carries the attribute, with the value written as «Talla 170 cm» or «Peso 70 kg». xd */
function newest(facts: Fact[], pattern: RegExp, label: string, unit: string): { fact: Fact; text: string; pattern: RegExp } | undefined {
  for (const fact of facts) {
    const value = pattern.exec(fact.description)?.[1];
    if (value) return { fact, text: `${label} ${value} ${unit}`, pattern };
  }
  return undefined;
}

function measurements(all: Fact[]): HTMLElement {
  const facts = [...all].sort((a, b) => b.recordedAt.localeCompare(a.recordedAt));
  const parsed = [newest(facts, HEIGHT, 'Talla', 'cm'), newest(facts, WEIGHT, 'Peso', 'kg')].filter((c) => c !== undefined);
  // A description that holds neither value (an older format) is shown as it is: the newest row stands for the current one. xd
  const [latest] = facts;
  const current = parsed.length ? parsed : latest ? [{ fact: latest, text: latest.description }] : [];
  // A row leaves «Valores anteriores» only when every value it holds is shown as current; one that also holds an older value stays (D-61). xd
  const isCurrent = (f: Fact, pattern: RegExp): boolean => !pattern.test(f.description) || parsed.some((c) => c.pattern === pattern && c.fact === f);
  const holdsValue = (f: Fact): boolean => HEIGHT.test(f.description) || WEIGHT.test(f.description);
  const fullyShown = (f: Fact): boolean => (holdsValue(f) ? isCurrent(f, HEIGHT) && isCurrent(f, WEIGHT) : !parsed.length && f === latest);
  const earlier = facts.filter((f) => !fullyShown(f));
  const parts: Node[] = [el('h3', { class: INLINE_TITLE, text: 'Estatura y peso', attrs: { id: 'h-medidas' } })];
  if (!current.length) parts.push(emptyLine('Sin estatura ni peso registrados.'));
  else parts.push(el('ul', { class: ROWS }, current.map((c) => factRow(c.fact, c.text))));
  if (earlier.length) {
    parts.push(el('details', {}, [
      el('summary', { class: MORE_SUMMARY, text: `Valores anteriores (${earlier.length})` }),
      el('ul', { class: ROWS }, earlier.map((f) => factRow(f))),
    ]));
  }
  return el('div', { class: 'flex flex-col gap-1', attrs: { 'aria-labelledby': 'h-medidas', role: 'group' } }, parts);
}

/** The health section of the record. xd */
export function healthSection(file: DoctorPatientFile): HTMLElement {
  const of = (kind: Fact['kind']): Fact[] => file.health.filter((f) => f.kind === kind);
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'h-salud' } }, [
    el('h2', { class: SECTION_TITLE, text: 'Salud', attrs: { id: 'h-salud' } }),
    el('p', { class: 'text-ink-soft', text: `Tipo de sangre: ${file.header.bloodType ?? 'sin registrar'}.` }),
    group('Alergias', 'h-alergias', of('allergy'), 'Sin alergias registradas.'),
    group('Padecimientos', 'h-padecimientos', of('condition'), 'Sin padecimientos registrados.'),
    measurements(of('measurement')),
  ]);
}
