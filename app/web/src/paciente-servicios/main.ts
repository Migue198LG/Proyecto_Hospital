// Owner: team front-paciente (UI-P11). Other teams change this file only through a reviewed PR.
// Entry point of «Servicios»: services of the patient and their minors (D-78; D-83), with the result read on demand (RN-14).
import '../style.css';
import { api } from '../api.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { NO_FILTERS, state } from './state.js';
import { render, type ViewActions } from './view.js';

const frame = await mountPatientFrame('servicios');

if (frame) {
  const { main, live, people } = frame;
  const focus = (id: string): void => document.getElementById(id)?.focus();
  const update = (): void => keepFocus(main, () => render(main, people, actions));
  const actions: ViewActions = {
    onSelect(key) { state.selected = key; update(); focus('detail-title'); },
    onResult(key) {
      const r = state.rows.find((x) => x.key === key);
      state.selected = key;
      state.showing = key;
      update();
      focus('result-title');
      if (!r || state.results[key]) return;
      delete state.results[key];
      api.serviceResult(r.requestId, r.person.patientId)
        .then((res) => { state.results[key] = res; })
        .catch(() => { state.results[key] = null; })
        .finally(() => { update(); focus('result-title'); });
    },
    onFilter(key, value) { state.filters[key] = value; update(); },
    onClear() { state.filters = { ...NO_FILTERS }; update(); },
    onRetry: load,
  };

  function load(): void {
    state.status = 'loading';
    update();
    Promise.all(people.map(async (person) => (await api.patientServices(person.patientId)).map((s) => ({ ...s, person, key: `${s.requestId}` }))))
      .then((all) => { state.rows = all.flat(); state.status = 'ready'; live.textContent = `${state.rows.length} servicios.`; })
      .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); })
      .finally(update);
  }

  load();
}
