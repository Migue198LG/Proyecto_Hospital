// Owner: team front-recepcion (D-147). Other teams change this file only through a reviewed PR.
// Entry point of «Ticket del paciente» for reception.
import '../style.css';
import { mountFrame } from '../recepcion-comun/frame.js';
import { runTicket } from '../ticket/run.js';

const frame = await mountFrame('ticket');
if (frame) runTicket(frame);
