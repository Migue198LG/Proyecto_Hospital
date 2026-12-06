// Owner: team front-paciente (UI-P01). xd
// Entry of Inicio: demo patient selector, booking link, staff links and server status. xd
import '../style.css';
import { api } from '../api.js';
import { setDemoPatientId } from '../shared/session.js';
import { currentSession, homeFor } from '../shared/auth.js';
import { el } from '../ui/dom.js';
import { renderPage } from '../ui/layout.js';
import { state } from './state.js';
import { render } from './view.js';

const main = renderPage('Inicio', 'Hospital Callejas: agende y consulte sus citas.');
const body = el('div');
const status = el('p', { class: 'mt-8 text-sm text-ink-soft', attrs: { 'aria-live': 'polite' } });
main.append(body, status);

function draw(): void {
  render(body, {
    onSelect: (id) => {
      state.selectedId = id;
      setDemoPatientId(id);
      draw();
    },
  });
}

async function loadPatients(): Promise<void> {
  try {
    state.patients = await api.sessionPatients();
    state.patientsStatus = 'ready';
  } catch (error) {
    state.patientsStatus = 'failed';
    state.patientsError = error instanceof Error ? error.message : 'No se pudieron cargar los pacientes.';
  }
  draw();
}

async function loadHealth(): Promise<void> {
  try {
    const health = await api.health();
    if (health.db === 'up') status.textContent = 'Conectado a la base de datos';
    else if (health.db === 'mock') status.textContent = 'Datos de demostración (sin base de datos)';
    else status.textContent = 'Servidor sin conexión a la base de datos';
  } catch {
    status.textContent = 'No se pudo conectar con el servidor';
  }
}

// Staff land on their own screen; Inicio is the patient's xd
void currentSession()
  .then((info) => {
    if (info.role !== 'patient') location.replace(homeFor(info.role));
  })
  .catch(() => undefined);

draw();
void loadPatients();
void loadHealth();
