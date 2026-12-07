// Public payment page for a consultation that reception booked for a patient without an account (D-139).
// It shows only status, amount, and deadline; the payment is simulated (D-38) with a visible rejection (D-138).
import { $, show, fieldError, busy, mxn } from '../ui';
import { findPayment, pay } from './mock';

const folio = $<HTMLInputElement>('#folio');
const linea = $<HTMLInputElement>('#linea');
const alertBox = $('#alerta');
const result = $('#resultado');

function showAlert(text: string): void {
  $('#alerta-texto').textContent = text;
  show(alertBox, true);
}

function render(status: 'pendiente' | 'pagada' | 'cancelada', amount: number, deadline: string): void {
  const st = $('#estado');
  st.className = 'status' + (status === 'pagada' ? ' paid' : status === 'cancelada' ? ' cancel' : '');
  st.textContent = status === 'pagada' ? 'Pagada, pendiente por atender' : status === 'cancelada' ? 'Cancelada por falta de pago' : 'Pendiente de pago';
  $('#monto').textContent = mxn(amount);
  const lim = $('#limite');
  lim.textContent = deadline;
  lim.classList.toggle('late', status === 'pendiente');
  show($('#pagar-acts'), status === 'pendiente');
  $('#ayuda').textContent =
    status === 'pagada' ? 'Listo. El día de su cita registre su llegada en recepción con una identificación oficial.'
    : status === 'cancelada' ? 'El plazo de 8 horas terminó y el horario se liberó. Para otra cita, acuda a recepción o cree una cuenta.'
    : '';
  show(result, true);
}

[folio, linea].forEach((i) => i.addEventListener('input', () => {
  fieldError($('#fld-folio'), '');
  fieldError($('#fld-linea'), '');
  show(alertBox, false);
  show(result, false);
}));

$<HTMLFormElement>('#form').addEventListener('submit', async (e) => {
  e.preventDefault();
  show(alertBox, false);
  show(result, false);
  const f = folio.value.trim();
  const l = linea.value.replace(/\s+/g, '');
  fieldError($('#fld-folio'), f ? '' : 'Escriba el folio de la cita.');
  fieldError($('#fld-linea'), l ? '' : 'Escriba la línea de captura completa.');
  if (!f) return folio.focus();
  if (!l) return linea.focus();
  const r = await busy($<HTMLButtonElement>('#buscar'), 'Buscando…', () => findPayment(f, l));
  // A folio or reference that does not match gets one message, without saying which of the two failed.
  if (!r.ok) return showAlert('No encontramos una cita con ese folio y esa línea de captura. Revíselos e intente de nuevo.');
  render(r.status, r.amount, r.deadline);
  $('#h-res').focus();
});

async function attempt(outcome: 'aprobado' | 'rechazado', button: HTMLButtonElement): Promise<void> {
  show(alertBox, false);
  const r = await busy(button, 'Procesando…', () => pay(folio.value, outcome));
  if (!r.ok) return showAlert('El pago fue rechazado y no se registró nada. Puede intentarlo de nuevo antes de la fecha límite.');
  render('pagada', 850, $('#limite').textContent ?? '');
}

$<HTMLButtonElement>('#pagar').addEventListener('click', (e) => attempt('aprobado', e.currentTarget as HTMLButtonElement));
$<HTMLButtonElement>('#rechazar').addEventListener('click', (e) => attempt('rechazado', e.currentTarget as HTMLButtonElement));
