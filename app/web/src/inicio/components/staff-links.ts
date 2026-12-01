// Owner: team front-paciente (UI-P01). xd
// Section with links to the hospital staff pages. xd
import { el } from '../../ui/dom.js';

const LINKS = [
  { href: '/medico.html', label: 'Médico', hint: 'Agenda del día' },
  { href: '/recepcion.html', label: 'Recepción', hint: 'Seguimiento de citas' },
  { href: '/caja.html', label: 'Caja', hint: 'Cobro de medicamentos y servicios' },
  { href: '/admin.html', label: 'Administración', hint: 'Revisión de casos' },
];

export function renderStaffLinks(): HTMLElement {
  const items = LINKS.map((link) =>
    el('li', {}, [
      el('a', { class: 'flex flex-col border border-line-soft px-4 py-3 hover:bg-mint-bg', attrs: { href: link.href } }, [
        el('span', { class: 'font-medium text-mint', text: link.label }),
        el('span', { class: 'text-sm text-ink-soft', text: link.hint }),
      ]),
    ]),
  );
  return el('section', { class: 'mt-10', attrs: { 'aria-labelledby': 'staff-title' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Personal del hospital', attrs: { id: 'staff-title' } }),
    el('p', { class: 'mt-1 text-sm text-ink-soft', text: 'Solo disponible dentro de la red del hospital.' }),
    el('ul', { class: 'mt-3 grid gap-3 sm:grid-cols-2' }, items),
  ]);
}
