// Owner: team front-acceso (UI-C00). Other teams change this file only through a reviewed PR.
// Fixed blocks of the home: hero, «De hoy a su consulta», specialties and services, and «Su visita».
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { state } from '../state.js';

const H2 = 'text-2xl font-semibold';
const BLOCK = 'flex flex-col gap-4 border-t border-line-soft py-10';
const LINK = 'font-medium text-mint underline underline-offset-4';

export function hero(): HTMLElement {
  return el('div', { class: 'flex flex-col gap-4' }, [
    el('h1', { class: 'text-3xl font-semibold sm:text-4xl', text: 'Su cita médica, en línea y a su hora' }),
    el('p', { class: 'text-lg', text: 'Elija especialidad, médico y horario, y pague en línea. El día de su cita, registre su llegada en recepción con una identificación oficial.' }),
    el('ul', { class: 'flex list-disc flex-col gap-1 pl-6' }, ['Desde su teléfono o computadora', 'Para usted o un menor vinculado a su cuenta', 'Pago en línea, no en caja']
      .map((t) => el('li', { text: t }))),
    el('a', { class: LINK, text: 'Ver especialidades', attrs: { href: '#especialidades' } }),
  ]);
}

const STEPS: [string, string, string, string][] = [
  ['10:00 a. m.', 'Lunes 2 de noviembre de 2026', 'Agende en línea', 'Elija especialidad, médico y horario, y reciba su línea de captura.'],
  ['6:00 p. m.', 'El mismo día, como límite', 'Pague su consulta', 'Tiene 8 horas para pagarla. La consulta no se paga en caja.'],
  ['8:45 a. m.', 'Jueves 5 de noviembre de 2026', 'Llegue a recepción',
    'Registre su llegada entre 8:45 y 9:15 a. m. con una identificación oficial, que recepción verifica; su consulta empieza a las 9:00 a. m.'],
];

export function steps(): HTMLElement {
  return el('section', { class: BLOCK, attrs: { 'aria-labelledby': 'steps-title' } }, [
    el('h2', { class: H2, text: 'De hoy a su consulta', attrs: { id: 'steps-title' } }),
    el('p', { class: 'text-ink-soft', text: 'Por ejemplo, para una consulta el jueves 5 de noviembre a las 9:00 a. m.' }),
    el('ol', { class: 'grid gap-4 md:grid-cols-3' }, STEPS.map(([time, when, title, text]) => el('li', { class: 'flex flex-col gap-1 rounded-lg bg-mint-bg p-4' }, [
      el('span', { class: 'text-2xl font-semibold text-mint', text: time }),
      el('span', { class: 'text-sm text-ink-soft', text: when }),
      el('h3', { class: 'mt-2 font-semibold', text: title }),
      el('p', { text }),
    ]))),
  ]);
}

const SERVICES: [string, number][] = [['Electrocardiograma', 450], ['Ecocardiograma', 1200], ['Análisis de sangre', 280], ['Radiografía', 650]];

export function specialties(onPick: (id: number) => void): HTMLElement {
  const list = state.specialties.map((s) => {
    const b = el('button', { class: 'flex min-h-11 w-full flex-col items-start rounded-md px-3 py-2 text-left hover:bg-mint-bg', attrs: { type: 'button' } }, [
      el('span', { class: 'font-medium', text: s.name }),
      el('span', { class: 'text-sm text-ink-soft', text: s.summary }),
      el('span', { class: 'sr-only', text: ': ver horarios' }),
    ]);
    b.addEventListener('click', () => onPick(s.id));
    return el('li', {}, [b]);
  });
  return el('section', { class: BLOCK, attrs: { id: 'especialidades', 'aria-labelledby': 'specialties-title' } }, [
    el('h2', { class: H2, text: 'Especialidades y servicios', attrs: { id: 'specialties-title' } }),
    el('p', { class: 'text-ink-soft', text: 'Consultas de 7:00 a. m. a 9:00 p. m., y servicios que puede reservar en línea.' }),
    el('div', { class: 'grid gap-8 md:grid-cols-2' }, [
      el('div', {}, [el('h3', { class: 'mb-2 text-lg font-semibold', text: 'Especialidades' }), el('ul', { class: 'grid gap-1 sm:grid-cols-2' }, list)]),
      el('div', { class: 'flex flex-col gap-3' }, [
        el('h3', { class: 'text-lg font-semibold', text: 'Algunos servicios' }),
        el('dl', {}, SERVICES.map(([name, price]) => el('div', { class: 'flex justify-between gap-4 border-b border-line-soft py-2' }, [el('dt', { text: name }), el('dd', { class: 'font-medium', text: formatMoney(price) })]))),
        el('p', { class: 'text-sm text-ink-soft', text: 'Se compran por separado de la consulta y se pagan al reservarlos, desde el siguiente horario de 30 minutos hasta tres meses después.' }),
        el('a', { class: LINK, text: 'Reservar un servicio', attrs: { href: '/final/iniciar-sesion.html' } }),
      ]),
    ]),
  ]);
}

const HOURS: [string, string, string][] = [
  ['Consultas', 'Turnos matutino y vespertino', '7:00 a. m. a 9:00 p. m.'],
  ['Servicios', 'Pagados al reservar, en línea o en caja', '24 horas'],
  ['Caja', 'Medicamentos y servicios', '24 horas'],
];

export function visit(): HTMLElement {
  return el('section', { class: BLOCK, attrs: { id: 'visita', 'aria-labelledby': 'visit-title' } }, [
    el('h2', { class: H2, text: 'Su visita', attrs: { id: 'visit-title' } }),
    el('div', { class: 'grid gap-8 md:grid-cols-2' }, [
      el('div', {}, [el('h3', { class: 'mb-2 text-lg font-semibold', text: 'Cómo llegar' }), el('p', { class: 'text-ink-soft', text: 'Dirección y mapa: por definir.' })]),
      el('div', {}, [
        el('h3', { class: 'mb-2 text-lg font-semibold', text: 'Horarios' }),
        el('dl', {}, HOURS.map(([name, note, hours]) => el('div', { class: 'flex justify-between gap-4 border-b border-line-soft py-2' }, [
          el('dt', {}, [el('span', { class: 'block font-medium', text: name }), el('span', { class: 'text-sm text-ink-soft', text: note })]),
          el('dd', { class: 'text-right', text: hours }),
        ]))),
      ]),
    ]),
  ]);
}
