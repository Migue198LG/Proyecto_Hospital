// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// Entry point of «Fecha y horario» of a service purchase (D-83): each choice is kept in the draft as it is made.
import '../style.css';
import { saveServices } from '../paciente-comun/draft.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { focusFirstError, keepFocus } from '../ui/controls.js';
import { draft, missing, pick, startOf, state } from './state.js';
import { render, type ViewActions } from './view.js';

if (!draft || !draft.lines.length) location.replace('/final/paciente/comprar-servicios.html');
const frame = draft && draft.lines.length ? await mountPatientFrame('servicios') : undefined;

if (frame && draft) {
  const { main, live, people } = frame;
  const d = draft;
  const set = (patch: Partial<ReturnType<typeof pick>>): void => { state.picks[state.current] = { ...pick(state.current), ...patch }; };
  const save = (): void => {
    for (const l of d.lines) {
      const p = pick(l.key);
      l.startAt = p.day && p.hour !== undefined ? startOf(p.day, p.hour) : '';
    }
    saveServices(d);
  };
  const update = (): void => keepFocus(main, () => render(main, people, d, actions));
  const change = (patch: Partial<ReturnType<typeof pick>>): void => { set(patch); save(); update(); };
  const actions: ViewActions = {
    onService(key) { state.current = key; state.tried = false; update(); },
    onMonth(month) { change({ month }); },
    onDay(day) { change({ day, shift: undefined, hour: undefined }); },
    onShift(shift) { change({ shift, hour: undefined }); },
    onHour(hour) { change({ hour }); },
    onGo() {
      save();
      const lack = missing();
      if (lack) {
        state.tried = true;
        state.current = lack;
        update();
        live.textContent = 'Falta elegir la fecha y el horario de un servicio.';
        focusFirstError(main);
        return;
      }
      location.href = '/final/paciente/servicios-revision.html';
    },
  };
  update();
}
