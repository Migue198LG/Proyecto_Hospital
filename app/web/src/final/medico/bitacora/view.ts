// Owner: team front-medico (D-114; D-117). Other teams change this file only through a reviewed PR. xd
// Bitácora de citas: the API has no doctor route for this log yet (the procedure usp_listar_bitacora_citas_paciente has none), so the page
// says so and shows no data. The diagnosis would show only for this doctor's attended appointments (D-142). xd
import { el } from '../../../ui/dom.js';
import { UNAVAILABLE } from '../comun/constantes.js';
import { readMore } from '../comun/piezas.js';

export function render(main: HTMLElement): void {
  const intro = readMore(
    'Cada cambio de estado de las citas de un paciente que ha atendido.',
    'El diagnóstico solo aparece en sus propias consultas atendidas.',
    'bitacora-ayuda',
  );
  main.replaceChildren(
    el('div', { class: 'mb-6' }, [el('h1', { class: 'text-2xl font-semibold', text: 'Bitácora de citas' }), intro]),
    el('h2', { class: 'text-lg font-semibold', text: UNAVAILABLE }),
    el('p', { class: 'text-ink-soft', text: 'La búsqueda de la bitácora de citas de un paciente aún no está conectada con el servidor.' }),
  );
}
