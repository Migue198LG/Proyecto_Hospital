// Owner: team front-paciente (UI-P05). xd
// Entry of Mis citas: appointments of the demo patient, newest first. xd
import '../style.css';
import { api } from '../api.js';
import { getDemoPatientId } from '../shared/session.js';
import { currentSession, homeFor } from '../shared/auth.js';
import { el } from '../ui/dom.js';
import { renderPage } from '../ui/layout.js';
import { renderAppointmentRow } from './components/appointment-row.js';

const main = renderPage('Mis citas', 'Sus consultas, de la más reciente a la más antigua.');
const live = el('p', { class: 'mt-6 text-ink-soft', attrs: { 'aria-live': 'polite' } });
const list = el('ul', { class: 'mt-4 grid gap-3' });
main.append(live, list);

const homeLink = el('a', { class: 'font-medium text-mint underline', text: 'Ir a Inicio', attrs: { href: '/' } });

async function load(patientId: number): Promise<void> {
  live.textContent = 'Cargando citas...';
  try {
    const items = await api.patientAppointments(patientId);
    live.textContent = items.length === 0 ? 'Aún no tiene citas.' : '';
    list.replaceChildren(...items.map(renderAppointmentRow));
  } catch (error) {
    live.textContent = error instanceof Error ? error.message : 'No se pudieron cargar las citas.';
    live.className = 'mt-6 text-error';
    const retry = el('button', { class: 'ml-3 font-medium text-mint underline', text: 'Reintentar', attrs: { type: 'button' } });
    retry.addEventListener('click', () => {
      live.className = 'mt-6 text-ink-soft';
      void load(patientId);
    });
    live.append(retry);
  }
}

// Staff have no appointments of their own: send them to their own screen xd
void currentSession().then((info) => { if (info.role !== 'patient') location.replace(homeFor(info.role)); }).catch(() => undefined);

// The patient comes from the session: the one chosen in Inicio when it belongs to the session, else its own record xd
api
  .sessionPatients()
  .then((patients) => {
    const chosen = getDemoPatientId();
    const patient = patients.find((p) => p.id === chosen) ?? patients[0];
    if (patient === undefined) {
      live.textContent = 'Esta cuenta no tiene pacientes asociados. ';
      live.append(homeLink);
    } else {
      void load(patient.id);
    }
  })
  .catch((error: unknown) => {
    live.textContent = error instanceof Error ? error.message : 'No se pudieron cargar las citas.';
  });
