// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Draws «Mis datos» from the state: loading, failed or the three sections. xd
import { COLS, FORM, TOP } from '../paciente-comun/look.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { account, type AccountActions } from './components/account.js';
import { health, type HealthActions } from './components/health.js';
import { personal, type PersonalActions } from './components/personal.js';
import { state } from './state.js';

export interface ViewActions {
  onRetry: () => void;
  personal: PersonalActions;
  health: HealthActions;
  account: AccountActions;
}

const INTRO = 'Sus datos personales y los datos de salud que usted reporta. Lo que registra su médico en consulta se muestra aparte y no se puede cambiar aquí.';

export function render(main: HTMLElement, a: ViewActions): void {
  const top = el('div', { class: TOP }, [heading('Mis datos', INTRO, 'portal')]);
  if (state.status === 'loading') return main.replaceChildren(top, message('loading', 'Cargando sus datos…'));
  if (state.status === 'failed') return main.replaceChildren(top, message('error', state.error), button('Intentar de nuevo', a.onRetry));
  main.replaceChildren(el('div', { class: COLS }, [el('div', { class: FORM }, [top, personal(a.personal), account(a.account), health(a.health)])]));
}
