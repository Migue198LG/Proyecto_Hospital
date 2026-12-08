// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// Entry point of «Comprar servicios», step 1 (D-77; D-83): services are bought apart from consultations.
import '../style.css';
import { api } from '../api.js';
import { saveServices } from '../paciente-comun/draft.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { chosen, keyOf, previous, state } from './state.js';
import { render, type ViewActions } from './view.js';

const frame = await mountPatientFrame('servicios');

if (frame) {
  const { main, live, people } = frame;
  const update = (): void => keepFocus(main, () => render(main, people, actions));
  const actions: ViewActions = {
    onPerson(id) { state.person = id; update(); },
    onArea(area) { state.area = area; update(); },
    onToggle(key, on) {
      state.picked = on ? [...state.picked, key] : state.picked.filter((k) => k !== key);
      state.tried = false;
      update();
    },
    onGo() {
      const picked = chosen();
      const who = people.find((p) => p.patientId === state.person);
      if (!picked.length || !who) {
        state.tried = true;
        update();
        live.textContent = 'Elija al menos un servicio para continuar.';
        focusFirstError(main);
        return;
      }
      // Hours already chosen for the same person survive going back; new services ask for theirs.
      const kept = previous && previous.patientId === who.patientId ? previous.lines : [];
      saveServices({
        patientId: who.patientId, personName: who.name,
        lines: picked.map((s) => ({ key: keyOf(s), serviceId: s.serviceId, specialtyId: s.specialtyId, name: s.name, laboratory: s.laboratory, price: s.price, startAt: kept.find((l) => l.key === keyOf(s))?.startAt ?? '' })),
      });
      location.href = '/final/paciente/servicios-horario.html';
    },
    onRetry: load,
  };

  function load(): void {
    state.status = 'loading';
    if (!people.some((p) => p.patientId === state.person)) state.person = people[0]?.patientId ?? 0;
    update();
    api.serviceCatalog()
      .then((list) => { state.catalog = list; state.picked = state.picked.filter((k) => list.some((s) => keyOf(s) === k)); state.status = 'ready'; })
      .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); })
      .finally(update);
  }

  load();
}
