// Owner: team front-admin (D-113). Other teams change this file only through a reviewed PR.
// Entry point of «Ticket del paciente» for the administrator.
import '../style.css';
import { mountFrame } from '../admin-comun/frame.js';
import { runTicket } from '../ticket/run.js';

const frame = await mountFrame('ticket');
if (frame) runTicket(frame);
