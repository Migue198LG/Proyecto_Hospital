// Public home: the next free consultation slots per specialty (real API: /api/specialties, /api/doctors, /api/doctors/:id/slots)
// and the specialty list. Consultations last two hours (D-32).
import { $, show } from '../ui';
import { api } from '../../api.js';

type Slot = { short: string; time: string; date: string; doctor: string };
type Specialty = { id: string; name: string; sub: string; icon: string; slots: Slot[] | undefined };

const GENERIC = '<circle cx="12" cy="12" r="8"/><path d="M12 8v8M8 12h8"/>';
const LOOK: Record<string, { sub: string; icon: string }> = {
  'Medicina general': { sub: 'Consulta general y prevención', icon: '<path d="M6 3v6a4 4 0 0 0 8 0V3"/><path d="M10 13v3a4 4 0 0 0 8 0v-2"/><circle cx="18" cy="12" r="2"/>' },
  'Cardiología': { sub: 'Corazón y presión arterial', icon: '<path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z"/><path d="M7 12h3l1.5-2.5 2 5 1.5-2.5H17"/>' },
  'Dermatología': { sub: 'Piel, cabello y uñas', icon: '<circle cx="12" cy="12" r="8"/><circle cx="9" cy="10" r="1"/><circle cx="14.5" cy="13.5" r="1.3"/><circle cx="10.5" cy="15" r=".8"/>' },
  'Ginecología': { sub: 'Salud de la mujer', icon: '<circle cx="12" cy="9" r="5"/><path d="M12 14v7M9 18h6"/>' },
  'Nefrología': { sub: 'Riñones y vías urinarias', icon: '<path d="M9 4c-3 0-5 3-5 7s2 9 5 9 3-3 3-5-2-2-2-4 2-2 2-4-1-3-3-3z"/><path d="M15 4c3 0 5 3 5 7s-2 9-5 9"/>' },
  'Nutrición': { sub: 'Alimentación y peso', icon: '<path d="M12 8c-4-2-8 1-7 6 1 4 4 7 7 6 3 1 6-2 7-6 1-5-3-8-7-6z"/><path d="M12 8c0-2 1-4 3-5"/>' },
  'Oftalmología': { sub: 'Ojos y vista', icon: '<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>' },
  'Oncología': { sub: 'Diagnóstico y tratamiento del cáncer', icon: '<path d="M12 3c-2 0-3 2-3 4 0 3 3 5 3 5s3-2 3-5c0-2-1-4-3-4z"/><path d="M12 12l-5 9M12 12l5 9"/>' },
  'Ortopedia': { sub: 'Huesos, articulaciones y lesiones', icon: '<path d="M8.5 6.5a2.5 2.5 0 1 0-3.5 3.5l9 9a2.5 2.5 0 1 0 3.5-3.5z"/><path d="M6.5 8.5L5 7M17.5 15.5L19 17"/>' },
  'Pediatría': { sub: 'Niñas, niños y adolescentes', icon: '<circle cx="12" cy="6" r="3"/><path d="M8 21v-6l-2-3 3-2h6l3 2-2 3v6"/>' },
};

let specialties: Specialty[] = [];
const SEARCH_DAYS = 14;
const WANTED = 3;

const TZ = 'America/Mexico_City';
const fmt = (o: Intl.DateTimeFormatOptions) => new Intl.DateTimeFormat('es-MX', { timeZone: TZ, ...o });
const cap = (t: string) => t.charAt(0).toUpperCase() + t.slice(1);
function toSlot(startAt: string, doctor: string): Slot {
  const d = new Date(startAt);
  const part = (o: Intl.DateTimeFormatOptions) => fmt(o).format(d).replace(/\./g, '');
  const short = `${part({ weekday: 'short' })} ${part({ day: 'numeric' })} ${part({ month: 'short' })}`;
  return { short: cap(short), time: fmt({ hour: 'numeric', minute: '2-digit', hour12: true }).format(d), date: cap(fmt({ weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(d)), doctor };
}
function dayText(offset: number): string {
  const d = new Date(Date.now() + offset * 86_400_000);
  return new Intl.DateTimeFormat('en-CA', { timeZone: TZ }).format(d); // YYYY-MM-DD
}

// The earliest free starts of the specialty, searched day by day over every doctor; consecutive starts of one doctor are skipped so slots do not overlap.
async function loadSlots(sp: Specialty): Promise<void> {
  const doctors = await api.doctors(Number(sp.id));
  const found: { at: string; slot: Slot }[] = [];
  for (let day = 0; day < SEARCH_DAYS && found.length < WANTED && doctors.length > 0; day += 1) {
    const date = dayText(day);
    const lists = await Promise.all(doctors.map((doc) => api.doctorSlots(doc.id, date).then((l) => ({ doc, l })).catch(() => ({ doc, l: [] }))));
    for (const { doc, l } of lists) {
      let lastEnd = '';
      for (const x of l) {
        if (x.startAt < lastEnd || new Date(x.startAt).getTime() <= Date.now()) continue;
        lastEnd = x.endAt;
        found.push({ at: x.startAt, slot: toSlot(x.startAt, doc.name) });
      }
    }
  }
  sp.slots = found.sort((a, b) => a.at.localeCompare(b.at)).slice(0, WANTED).map((f) => f.slot);
}

const select = $<HTMLSelectElement>('#esp');
let current = '';
let idx = 0;

function render(): void {
  const sp = specialties.find((x) => x.id === current);
  if (!sp) return;
  if (sp.slots === undefined) {
    select.value = current;
    show($('#hora'), false);
    show($('#fecha'), false);
    show($('#sin-horario'), false);
    show($('#apartar'), false);
    $('#medico').textContent = 'Buscando el próximo horario libre…';
    $('#otros').replaceChildren();
    void loadSlots(sp).catch(() => { sp.slots = []; }).then(() => { if (current === sp.id) render(); });
    return;
  }
  const has = sp.slots.length > 0;
  const i = Math.min(idx, Math.max(0, sp.slots.length - 1));
  const slot = sp.slots[i] ?? { short: '', time: '', date: '', doctor: '' };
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
    sp.slots.forEach((o: Slot, j: number) => {
      if (j === i) return;
      const b = document.createElement('button');
      b.type = 'button';
      const [, day, month] = o.short.split(' ');
      b.textContent = `${o.time}, ${(o.short.split(' ')[0] ?? '').toLowerCase()} ${day ?? ''} ${month ?? ''}`;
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

function build(): void {
  select.replaceChildren(...specialties.map((x) => new Option(x.name.toLowerCase(), x.id)));

  $('#especialidades-lista').replaceChildren(...specialties.map((x) => {
    const li = document.createElement('li');
    li.innerHTML = `<a href="#agendar"><svg width="30" height="30" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${x.icon}</svg><span><b></b><span class="sub"></span></span><span class="sr">: ver horarios</span></a>`;
    li.querySelector('b')!.textContent = x.name;
    li.querySelector('.sub')!.textContent = x.sub;
    li.querySelector('a')!.addEventListener('click', () => setTimeout(() => choose(x.id, true), 0));
    return li;
  }));
  select.addEventListener('change', () => choose(select.value));
  choose(specialties.find((x) => x.name === 'Cardiología')?.id ?? specialties[0]?.id ?? '');
}

api.specialties().then((list) => {
  specialties = list.map((x) => ({ id: String(x.id), name: x.name, sub: LOOK[x.name]?.sub ?? '', icon: LOOK[x.name]?.icon ?? GENERIC, slots: undefined }));
  build();
}).catch(() => {
  $('#medico').textContent = 'No se pudieron cargar los horarios. Intente de nuevo en unos minutos.';
});
