// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// UI-D02 Consulta: the consultation in progress with server-side autosave and revision check, explicit atomic closure that creates the
// final prescription, and the declaration of an incomplete consultation (D-30; RN-45; D-57; D-79; D-81; D-112; D-142). xd
import '../../../style.css';
import { mountDoctorFrame } from '../comun/marco.js';
import { param } from '../comun/reglas.js';
import { createPage } from './page.js';
import { state } from './state.js';

const frame = await mountDoctorFrame('consultas');
if (frame) {
  state.folio = param('cita');
  state.dayHint = param('dia');
  // A pending or running save is lost if the tab closes: ask first. xd
  window.addEventListener('beforeunload', (event) => {
    if (state.dirty || state.saving) event.preventDefault();
  });
  await createPage(frame).reloadQuietly();
}
