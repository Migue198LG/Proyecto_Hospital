// Owner: team front-acceso (UI-C00). Other teams change this file only through a reviewed PR.
// Fixed blocks of the home: hero, «De hoy a su consulta», specialties and services, and «Su visita».
import { DOC_REF } from '../../acceso-comun/doc-ref.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { icon, type IconName } from '../../ui/icon.js';
import { LINK_ACTION, LINK_ACTION_LG } from '../../ui/look-form.js';
import { state } from '../state.js';

/** Each block of the home: a 2 px line above (none on the first), 64 px above and below; its grids answer to the block's width. xd */
export const BLOCK = '@container flex flex-col gap-7 border-t-2 border-line py-16 first:border-t-0';
export const H2 = 'text-4xl font-semibold tracking-[-0.01em]';
const INTRO = '-mt-3.5 max-w-[60ch] text-lg text-ink-soft';
const H3 = 'text-xl font-semibold';

export function hero(): HTMLElement {
  // Title, text, link, then the list in one row (the canvas order); the stressed part of the title is mint, as the canvas draws it. xd
  return el('div', { class: 'flex min-w-0 grow-999 basis-115 flex-col gap-5.5' }, [
    el('h1', { class: 'max-w-[15ch] text-[length:clamp(38px,5.4vw,64px)] leading-[1.04] font-normal tracking-[-0.02em] text-balance' }, [
      'Su cita médica, ', el('span', { class: 'font-semibold text-mint', text: 'en línea y a su hora' }),
    ]),
    el('p', { class: 'max-w-[46ch] text-lg text-ink-soft', text: 'Elija especialidad, médico y horario, y pague en línea. El día de su cita, registre su llegada en recepción con una identificación oficial.' }),
    el('a', { class: `${LINK_ACTION_LG} self-start`, text: 'Ver especialidades', attrs: { href: '#especialidades' } }),
    el('ul', { class: 'flex flex-wrap gap-x-5.5 gap-y-2 text-base' }, ['Desde su teléfono o computadora', 'Para usted o un menor vinculado a su cuenta', 'Pago en línea, no en caja']
      .map((t) => el('li', { class: 'flex items-center gap-2' }, [icon('check', { size: 16, class: 'size-4.5 flex-none text-mint' }), t]))),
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
    el('p', { class: INTRO, text: 'Por ejemplo, para una consulta el jueves 5 de noviembre a las 9:00 a. m.' }),
    // Three flat columns (one under 720 px of the block), the time large and in ink. xd
    el('ol', { class: 'grid grid-cols-1 gap-6 @min-[721px]:grid-cols-3 @min-[721px]:gap-8' }, STEPS.map(([time, when, title, text]) => el('li', { class: 'flex flex-col gap-2' }, [
      el('span', { class: 'text-[length:clamp(30px,3.4vw,44px)] leading-none font-semibold tracking-[-0.02em]', text: time }),
      el('span', { class: 'text-sm text-ink-soft', text: when }),
      el('h3', { class: `mt-1 ${H3}`, text: title }),
      el('p', { class: 'text-ink-soft', text }),
    ]))),
  ]);
}

// The canvas illustration of each specialty (30 px, mint); a name without one gets no icon. xd
const SPEC_ICON: Record<string, IconName> = {
  'Medicina general': 'spec-general-medicine', 'Cardiología': 'spec-cardiology', 'Dermatología': 'spec-dermatology', 'Ginecología': 'spec-gynecology',
  'Nefrología': 'spec-nephrology', 'Nutrición': 'spec-nutrition', 'Oftalmología': 'spec-ophthalmology', 'Oncología': 'spec-oncology',
  'Ortopedia': 'spec-orthopedics', 'Pediatría': 'spec-pediatrics',
};

const SERVICES: [string, number][] = [['Electrocardiograma', 450], ['Ecocardiograma', 1200], ['Análisis de sangre', 280], ['Radiografía', 650]];

export function specialties(onPick: (id: number) => void): HTMLElement {
  const list = state.specialties.map((s) => {
    // A flat row with a line below; the name turns mint and underlined on hover. xd
    const name = SPEC_ICON[s.name];
    const b = el('button', { class: 'group flex min-h-16 w-full cursor-pointer items-center gap-3.5 border-b border-line-soft py-2 text-left text-ink', attrs: { type: 'button' } }, [
      ...(name ? [icon(name, { size: 30, class: 'flex-none text-mint' })] : []),
      el('span', { class: 'flex min-w-0 flex-col' }, [
        el('span', { class: 'text-lg font-semibold group-hover:text-mint group-hover:underline group-hover:underline-offset-3', text: s.name }),
        el('span', { class: 'text-sm text-ink-soft', text: s.summary }),
        el('span', { class: 'sr-only', text: ': ver horarios' }),
      ]),
    ]);
    b.addEventListener('click', () => onPick(s.id));
    return el('li', {}, [b]);
  });
  return el('section', { class: BLOCK, attrs: { id: 'especialidades', 'aria-labelledby': 'specialties-title' } }, [
    el('h2', { class: H2, text: 'Especialidades y servicios', attrs: { id: 'specialties-title' } }),
    el('p', { class: INTRO, text: 'Consultas de 7:00 a. m. a 9:00 p. m., y servicios que puede reservar en línea.' }),
    el('div', { class: 'grid grid-cols-1 gap-x-16 gap-y-10 @min-[821px]:grid-cols-[minmax(0,1.3fr)_minmax(0,1fr)]' }, [
      el('div', {}, [el('h3', { class: `mb-2.5 ${H3}`, text: 'Especialidades' }), el('ul', { class: 'grid grid-cols-1 gap-x-6 @min-[481px]:grid-cols-2' }, list)]),
      el('div', { class: 'flex flex-col' }, [
        el('h3', { class: `mb-2.5 ${H3}`, text: 'Algunos servicios' }),
        el('dl', {}, SERVICES.map(([name, price]) => el('div', { class: 'flex min-h-16 items-baseline justify-between gap-4 border-b border-line-soft py-2' }, [
          el('dt', { class: 'text-lg', text: name }), el('dd', { class: 'font-medium whitespace-nowrap', text: formatMoney(price) }),
        ]))),
        el('p', { class: 'mt-2 flex flex-wrap items-center gap-x-4 text-base text-ink-soft' }, [
          el('span', { text: 'Se compran por separado de la consulta y se pagan al reservarlos, desde el siguiente horario de 30 minutos hasta tres meses después.' }),
          el('a', { class: LINK_ACTION, text: 'Reservar un servicio', attrs: { href: '/final/iniciar-sesion.html' } }),
        ]),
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
    el('div', { class: 'grid grid-cols-1 gap-x-16 gap-y-10 @min-[821px]:grid-cols-[minmax(0,1.2fr)_minmax(0,1fr)]' }, [
      el('div', {}, [el('h3', { class: `mb-1.5 ${H3}`, text: 'Cómo llegar' }), el('p', { class: 'max-w-[60ch]' }, [el('span', { class: DOC_REF, text: 'Dirección y mapa: por definir.' })])]),
      el('div', {}, [
        el('h3', { class: `mb-1.5 ${H3}`, text: 'Horarios' }),
        // The hours under a 2 px ink line: the name and its note at the left, the hours at the right. xd
        el('dl', { class: 'border-t-2 border-ink' }, HOURS.map(([name, note, hours]) => el('div', { class: 'grid grid-cols-[minmax(0,1fr)_auto] gap-x-4 gap-y-1 border-b border-line-soft py-3' }, [
          el('dt', { class: 'font-medium' }, [el('span', { class: 'block', text: name }), el('span', { class: 'block text-sm font-normal text-ink-soft', text: note })]),
          el('dd', { class: 'text-right font-medium', text: hours }),
        ]))),
      ]),
    ]),
  ]);
}
