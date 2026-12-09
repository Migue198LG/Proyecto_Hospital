// Owner: team front-acceso (UI-C00). Other teams change this file only through a reviewed PR.
// Entry point of the public home: the specialties (/api/specialties) and the next free slots of the one chosen.
import '../style.css';
import { mountPublicFrame } from '../acceso-comun/frame.js';
import { api } from '../api.js';
import { keepFocus } from '../ui/controls.js';
import { formatDate, formatTime } from '../ui/format.js';
import { nextSlots } from './slots.js';
import { currentSpecialty, state, SUMMARY } from './state.js';
import { render, type ViewActions } from './view.js';

const { main, live } = mountPublicFrame('full', [
  ['Agendar cita', '#agendar'], ['Especialidades', '#especialidades'], ['Su visita', '#visita'], ['Preguntas', '#preguntas'],
  ['Pagar con línea de captura', '/final/pagar-linea-captura.html'],
], [['Iniciar sesión', '/final/iniciar-sesion.html'], ['Crear cuenta', '/final/crear-cuenta.html']]);

const actions: ViewActions = {
  onSpecialty: choose,
  onSlot(index) {
    state.index = index;
    update();
    announce();
  },
  onPick(id) {
    choose(id);
    document.getElementById('specialty')?.focus();
  },
};

function update(): void {
  keepFocus(main, () => render(main, actions));
}

function announce(): void {
  const sp = currentSpecialty();
  const slot = sp?.slots?.[state.index];
  if (!sp || sp.slots === undefined) return;
  live.textContent = slot ? `${sp.name}: ${formatTime(slot.startAt)}, ${formatDate(slot.startAt)}, con ${slot.doctor}.` : `${sp.name}: sin horarios por ahora.`;
}

function choose(id: number): void {
  state.current = id;
  state.index = 0;
  const sp = currentSpecialty();
  update();
  if (!sp || sp.slots !== undefined) return announce();
  nextSlots(sp.id)
    .then((slots) => { sp.slots = slots; })
    .catch(() => { sp.failed = true; sp.slots = []; })
    .finally(() => {
      if (state.current !== sp.id) return;
      update();
      announce();
    });
}

update();
api.specialties()
  .then((list) => {
    state.specialties = list.map((s) => ({ id: s.id, name: s.name, summary: SUMMARY[s.name] ?? '', slots: undefined, failed: false }));
    state.status = 'ready';
    choose(state.specialties.find((s) => s.name === 'Cardiología')?.id ?? state.specialties[0]?.id ?? 0);
  })
  .catch(() => {
    state.status = 'failed';
    update();
  });
