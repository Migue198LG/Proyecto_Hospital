// Owner: team front-acceso (UI-C01). Other teams change this file only through a reviewed PR.
// «¿Olvidó su contraseña?»: the system sends no e-mail (D-76), so the password is reset in person (D-136).
import { el } from '../../ui/dom.js';

export function forgot(): HTMLElement {
  return el('details', { class: 'rounded-md border border-line-soft px-3 py-2' }, [
    el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium text-mint', text: '¿Olvidó su contraseña?' }),
    el('p', { class: 'mt-2', text: 'Por seguridad, el sistema no envía correos para recuperarla.' }),
    el('p', {
      class: 'mt-2',
      text: 'Acuda al hospital con una identificación oficial: si es paciente o personal del hospital, a recepción; si es recepcionista, con la administración. Ahí le darán una contraseña temporal que deberá cambiar al entrar.',
    }),
  ]);
}
