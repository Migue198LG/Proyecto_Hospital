// Owner: team front-acceso (UI-C01). Other teams change this file only through a reviewed PR.
// «¿Olvidó su contraseña?»: the system sends no e-mail (D-76), so the password is reset in person (D-136).
import { MORE_BODY } from '../../acceso-comun/look.js';
import { el } from '../../ui/dom.js';
import { MORE_SUMMARY, MORE_TEXT } from '../../ui/look-form.js';

export function forgot(): HTMLElement {
  // No box: a mint summary close under the password field, and the text in a 70-character column. xd
  return el('details', { class: `${MORE_TEXT} -mt-2.5` }, [
    el('summary', { class: `${MORE_SUMMARY} [&::-webkit-details-marker]:hidden`, text: '¿Olvidó su contraseña?' }),
    el('div', { class: MORE_BODY }, [
      el('p', { text: 'Por seguridad, el sistema no envía correos para recuperarla.' }),
      el('p', {
        text: 'Acuda al hospital con una identificación oficial: si es paciente o personal del hospital, a recepción; si es recepcionista, con la administración. Ahí le darán una contraseña temporal que deberá cambiar al entrar.',
      }),
    ]),
  ]);
}
