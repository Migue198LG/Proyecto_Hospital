// Owner: team front-recepcion (UI-R01–UI-R08). Other teams change this file only through a reviewed PR.
// Reception's menu on the shared staff frame.
import { mountStaffFrame, type Frame } from '../ui/staff-frame.js';

export type { Frame };
export type PageId = 'llegadas' | 'registro' | 'servicios' | 'seguimiento' | 'sin-costo' | 'cancelaciones' | 'personal' | 'horarios' | 'paciente' | 'ticket';

const PAGES: [PageId, string, string][] = [
  ['llegadas', 'Llegadas de hoy', '/recepcion-llegadas.html'],
  ['registro', 'Registro del día', '/recepcion-registro.html'],
  ['servicios', 'Compra de servicios', '/recepcion-servicios.html'],
  ['seguimiento', 'Consultas en curso', '/recepcion-seguimiento.html'],
  ['sin-costo', 'Citas sin costo', '/recepcion-sin-costo.html'],
  ['cancelaciones', 'Cancelaciones', '/recepcion-cancelaciones.html'],
  ['personal', 'Personal', '/recepcion-personal.html'],
  ['horarios', 'Horarios de médicos', '/recepcion-horarios.html'],
  ['paciente', 'Registrar paciente', '/recepcion-paciente.html'],
  ['ticket', 'Ticket del paciente', '/recepcion-ticket.html'],
];

export const mountFrame = (current: PageId): Promise<Frame | undefined> =>
  mountStaffFrame({ role: 'receptionist', area: 'Recepción', menuLabel: 'Menú de recepción', pages: PAGES, current });
