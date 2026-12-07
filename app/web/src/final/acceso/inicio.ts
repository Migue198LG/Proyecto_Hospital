// Public home: the next free consultation slot per specialty and the specialty list.
// Fictional slots; consultations last two hours (D-32), so one doctor's slots never overlap.
import { $, show } from '../ui';

type Slot = { short: string; time: string; date: string; doctor: string };
type Specialty = { id: string; name: string; sub: string; icon: string; slots: Slot[] };

const s = (short: string, time: string, date: string, doctor: string): Slot => ({ short, time, date, doctor });

const specialties: Specialty[] = [
  { id: 'mg', name: 'Medicina general', sub: 'Consulta general y prevención', icon: '<path d="M6 3v6a4 4 0 0 0 8 0V3"/><path d="M10 13v3a4 4 0 0 0 8 0v-2"/><circle cx="18" cy="12" r="2"/>',
    slots: [s('Mié 4 nov', '11:00 a. m.', 'Miércoles 4 de noviembre de 2026', 'Dr. Andrés Salas Quiroga'), s('Jue 5 nov', '5:00 p. m.', 'Jueves 5 de noviembre de 2026', 'Dra. Inés Ochoa Villar')] },
  { id: 'card', name: 'Cardiología', sub: 'Corazón y presión arterial', icon: '<path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z"/><path d="M7 12h3l1.5-2.5 2 5 1.5-2.5H17"/>',
    slots: [s('Jue 5 nov', '9:00 a. m.', 'Jueves 5 de noviembre de 2026', 'Dra. Marisol Treviño Cárdenas'), s('Jue 5 nov', '11:00 a. m.', 'Jueves 5 de noviembre de 2026', 'Dra. Marisol Treviño Cárdenas'), s('Vie 6 nov', '3:00 p. m.', 'Viernes 6 de noviembre de 2026', 'Dr. Joaquín Ibarra Luna')] },
  { id: 'derm', name: 'Dermatología', sub: 'Piel, cabello y uñas', icon: '<circle cx="12" cy="12" r="8"/><circle cx="9" cy="10" r="1"/><circle cx="14.5" cy="13.5" r="1.3"/><circle cx="10.5" cy="15" r=".8"/>', slots: [] },
  { id: 'gine', name: 'Ginecología', sub: 'Salud de la mujer', icon: '<circle cx="12" cy="9" r="5"/><path d="M12 14v7M9 18h6"/>',
    slots: [s('Vie 6 nov', '4:30 p. m.', 'Viernes 6 de noviembre de 2026', 'Dra. Patricia Robles Méndez'), s('Lun 9 nov', '2:00 p. m.', 'Lunes 9 de noviembre de 2026', 'Dra. Patricia Robles Méndez')] },
  { id: 'nefro', name: 'Nefrología', sub: 'Riñones y vías urinarias', icon: '<path d="M9 4c-3 0-5 3-5 7s2 9 5 9 3-3 3-5-2-2-2-4 2-2 2-4-1-3-3-3z"/><path d="M15 4c3 0 5 3 5 7s-2 9-5 9"/>',
    slots: [s('Mié 11 nov', '10:00 a. m.', 'Miércoles 11 de noviembre de 2026', 'Dr. Héctor Camacho Ríos')] },
  { id: 'nutri', name: 'Nutrición', sub: 'Alimentación y peso', icon: '<path d="M12 8c-4-2-8 1-7 6 1 4 4 7 7 6 3 1 6-2 7-6 1-5-3-8-7-6z"/><path d="M12 8c0-2 1-4 3-5"/>',
    slots: [s('Jue 5 nov', '2:00 p. m.', 'Jueves 5 de noviembre de 2026', 'Dra. Daniela Zamora Pineda'), s('Vie 6 nov', '4:30 p. m.', 'Viernes 6 de noviembre de 2026', 'Dra. Daniela Zamora Pineda')] },
  { id: 'oftal', name: 'Oftalmología', sub: 'Ojos y vista', icon: '<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
    slots: [s('Mié 4 nov', '8:00 a. m.', 'Miércoles 4 de noviembre de 2026', 'Dra. Sofía Quintero Lara')] },
  { id: 'onco', name: 'Oncología', sub: 'Diagnóstico y tratamiento del cáncer', icon: '<path d="M12 3c-2 0-3 2-3 4 0 3 3 5 3 5s3-2 3-5c0-2-1-4-3-4z"/><path d="M12 12l-5 9M12 12l5 9"/>',
    slots: [s('Lun 9 nov', '12:00 p. m.', 'Lunes 9 de noviembre de 2026', 'Dr. Emilio Navarro Fuentes')] },
  { id: 'orto', name: 'Ortopedia', sub: 'Huesos, articulaciones y lesiones', icon: '<path d="M8.5 6.5a2.5 2.5 0 1 0-3.5 3.5l9 9a2.5 2.5 0 1 0 3.5-3.5z"/><path d="M6.5 8.5L5 7M17.5 15.5L19 17"/>',
    slots: [s('Lun 9 nov', '7:00 a. m.', 'Lunes 9 de noviembre de 2026', 'Dr. Tomás Vega Arriaga'), s('Mar 10 nov', '10:00 a. m.', 'Martes 10 de noviembre de 2026', 'Dr. Tomás Vega Arriaga')] },
  { id: 'pedi', name: 'Pediatría', sub: 'Niñas, niños y adolescentes', icon: '<circle cx="12" cy="6" r="3"/><path d="M8 21v-6l-2-3 3-2h6l3 2-2 3v6"/>',
    slots: [s('Mié 4 nov', '12:00 p. m.', 'Miércoles 4 de noviembre de 2026', 'Dr. Ramiro Luna Estrada'), s('Lun 9 nov', '8:00 a. m.', 'Lunes 9 de noviembre de 2026', 'Dr. Ramiro Luna Estrada')] },
];

const select = $<HTMLSelectElement>('#esp');
let current = 'card';
let idx = 0;

function render(): void {
  const sp = specialties.find((x) => x.id === current)!;
  const has = sp.slots.length > 0;
  const i = Math.min(idx, Math.max(0, sp.slots.length - 1));
  const slot = sp.slots[i];
  select.value = current;
  $('#hora').textContent = has ? slot.time : '';
  $('#fecha').textContent = has ? slot.date : '';
  $('#medico').textContent = has ? `con ${slot.doctor}.` : '';
  show($('#hora'), has);
  show($('#fecha'), has);
  show($('#sin-horario'), !has);
  show($('#apartar'), has);

  const others = $('#otros');
  others.replaceChildren();
  if (!has) {
    others.textContent = 'Elija otra especialidad para ver su próximo horario libre.';
  } else if (sp.slots.length === 1) {
    others.textContent = 'Es el único horario libre por ahora.';
  } else {
    const label = document.createElement('span');
    label.textContent = 'Otros horarios:';
    others.append(label);
    sp.slots.forEach((o, j) => {
      if (j === i) return;
      const b = document.createElement('button');
      b.type = 'button';
      const [, day, month] = o.short.split(' ');
      b.textContent = `${o.time}, ${o.short.split(' ')[0].toLowerCase()} ${day} ${month}`;
      b.setAttribute('aria-label', `Ver ${o.date}, ${o.time}`);
      b.addEventListener('click', () => { idx = j; render(); });
      others.append(b);
    });
  }
}

function choose(id: string, focus = false): void {
  current = id;
  idx = 0;
  render();
  if (focus) select.focus();
}

select.replaceChildren(...specialties.map((x) => new Option(x.name.toLowerCase(), x.id)));
select.addEventListener('change', () => choose(select.value));

$('#especialidades-lista').replaceChildren(...specialties.map((x) => {
  const li = document.createElement('li');
  li.innerHTML = `<a href="#agendar"><svg width="30" height="30" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${x.icon}</svg><span><b></b><span class="sub"></span></span><span class="sr">: ver horarios</span></a>`;
  li.querySelector('b')!.textContent = x.name;
  li.querySelector('.sub')!.textContent = x.sub;
  li.querySelector('a')!.addEventListener('click', () => setTimeout(() => choose(x.id, true), 0));
  return li;
}));

render();
