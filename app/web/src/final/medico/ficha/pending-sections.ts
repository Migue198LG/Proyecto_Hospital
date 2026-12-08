// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The sections of the patient's file that have no doctor endpoint yet: previous consultations and service results. They never show
// simulated data (D-142: a previous consultation will show its prescription only when this doctor issued it). xd
import { unavailableSection } from '../comun/piezas.js';

export const previousConsultations = (): HTMLElement => unavailableSection('Consultas anteriores', 'h-ant');

export const serviceResults = (): HTMLElement => unavailableSection('Resultados de servicios', 'h-res');
