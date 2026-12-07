// Owner: team front-medico (D-114; D-117). Other teams change this file only through a reviewed PR. xd
// Bitácora de citas of the doctor: every status change of a patient's appointments with the rubric columns. xd
import '../../../style.css';
import { mountDoctorFrame } from '../comun/marco.js';
import { render } from './view.js';

const frame = await mountDoctorFrame('bitacora');
if (frame) {
  render(frame.main);
  frame.live.textContent = 'Bitácora de citas.';
}
