// Owner: team front-medico (UI-D02). Other teams change this file only through a reviewed PR. xd
// Entry point of Consultas: doctor frame, today's list, earlier days when «Anteriores» opens, search, start and the row from Agenda. xd
import '../../../style.css';
import { doctorApi } from '../../../api-medico.js';
import { appointment, findAppointment, forgetDays, loadDays, type Appt } from '../comun/citas.js';
import { errorText, isOffNetwork, showFailure } from '../comun/fallo.js';
import { dayRange, keyInSentence, todayKey } from '../comun/fechas.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { busy } from '../comun/piezas.js';
import { apptHref, param, pastListed, toClose } from '../comun/reglas.js';
import { loadRequests } from '../comun/solicitudes.js';
import { PAST_DAYS } from '../comun/constantes.js';
import { clearFilters, setTab, state, type ConsultasTab, type Filters } from './state.js';
import { render } from './view.js';

// Decides the tab and the notice for the folio Agenda linked to; the row is highlighted when it is listed. xd
async function locate(folio: string): Promise<void> {
  state.highlight = folio;
  const found = await findAppointment(folio, param('dia'));
  const today = todayKey();
  if (!found) state.notice = 'No encontramos esa cita en su agenda.';
  else if (toClose(found) || found.localDate === today) return;
  else if (found.localDate > today) state.notice = `Esa consulta es el ${keyInSentence(found.localDate)}; aparecerá en «Hoy» ese día.`;
  else if (pastListed(found)) state.tab = 'anteriores';
  else state.notice = 'Esa consulta ya pasó y no aparece en «Anteriores» porque no se atendió.';
  if (state.notice) state.highlight = '';
}

// Redraws from the state; the element that had the focus (a tab, a filter) gets it back after the redraw. xd
function draw(frame: DoctorFrame): void {
  const focused = document.activeElement instanceof HTMLElement ? document.activeElement.id : '';
  render(frame.main, {
    onSelect: (tab: ConsultasTab) => selectTab(frame, tab),
    onApply: (filters: Filters) => applyFilters(frame, filters),
    onClear: () => applyFilters(frame, undefined),
    onStart: (appt, button) => void startConsultation(frame, appt, button),
    onRetryPast: () => loadPast(frame, true),
  });
  if (focused) document.getElementById(focused)?.focus();
}

const focusHighlight = (): void => document.getElementById(`cita-${state.highlight}`)?.focus();

function applyFilters(frame: DoctorFrame, filters: Filters | undefined): void {
  if (filters) state.filters = filters;
  else clearFilters();
  draw(frame);
  frame.live.textContent = 'Resultados actualizados.';
  frame.main.querySelector<HTMLElement>('#f-texto')?.focus();
}

// Earlier days are asked the first time «Anteriores» opens (or on retry); `toRow` moves the focus to the row sent from Agenda. xd
function loadPast(frame: DoctorFrame, retry = false, toRow = false): void {
  if (state.past === 'loading' || state.past === 'ready' || (state.past === 'failed' && !retry)) return;
  state.past = 'loading';
  draw(frame);
  frame.live.textContent = 'Cargando consultas anteriores…';
  loadDays(dayRange(todayKey(), -PAST_DAYS))
    .then(() => {
      state.past = 'ready';
      draw(frame);
      frame.live.textContent = 'Consultas anteriores cargadas.';
      if (toRow) focusHighlight();
    })
    .catch((error: unknown) => {
      state.past = 'failed';
      state.pastError = error;
      // Off the hospital network the whole page is blocked (D-122), not only this list. xd
      if (isOffNetwork(error)) return showFailure(frame.main, frame.live, error, () => location.reload());
      draw(frame);
      frame.live.textContent = errorText(error);
    });
}

function selectTab(frame: DoctorFrame, tab: ConsultasTab): void {
  setTab(tab);
  if (tab === 'anteriores') loadPast(frame);
  draw(frame);
}

async function startConsultation(frame: DoctorFrame, appt: Appt, button: HTMLButtonElement): Promise<void> {
  state.startError = '';
  try {
    await busy(button, 'Iniciando…', () => doctorApi.startConsultation(appt.folio));
    forgetDays();
    location.assign(apptHref('consulta', appointment(appt.folio) ?? appt));
  } catch (error) {
    state.startError = `No se pudo iniciar la consulta. ${errorText(error)}`;
    frame.live.textContent = state.startError;
    draw(frame);
    frame.main.querySelector<HTMLElement>('[role="alert"]')?.focus();
  }
}

async function load(frame: DoctorFrame): Promise<void> {
  frame.live.textContent = 'Cargando…';
  try {
    await Promise.all([loadDays([todayKey()]), loadRequests()]);
    if (param('cita')) await locate(param('cita'));
  } catch (error) {
    showFailure(frame.main, frame.live, error, () => void load(frame));
    return;
  }
  draw(frame);
  frame.live.textContent = 'Consultas cargadas.';
  if (state.tab === 'anteriores') loadPast(frame, false, true);
  else focusHighlight();
}

const frame = await mountDoctorFrame('consultas');
if (frame) await load(frame);
