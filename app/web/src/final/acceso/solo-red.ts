// UI-C03: hospital network required (D-41; D-134) and ended sessions (D-135). The server will send the case;
// in the static front it comes in ?caso=. No network details, VPN, or addresses are ever shown.
import { $, show } from '../ui';

const cases = {
  fuera: ['Disponible solo desde la red del hospital', 'Esta función solo se puede usar desde un equipo conectado a la red del hospital, dentro del hospital.', 'Cuando esté en el hospital y conectado a su red, vuelva a intentarlo.'],
  salio: ['Disponible solo desde la red del hospital', 'Su sesión se abrió en el hospital, pero el equipo ya no está conectado a su red. Por eso se bloqueó esta función.', 'Su sesión sigue abierta: en cuanto el equipo vuelva a la red del hospital podrá continuar. No se perdió lo que ya estaba guardado.'],
  'vencida-personal': ['Su sesión terminó', 'Por seguridad, la sesión del personal se cierra después de 15 minutos sin uso.', 'Inicie sesión de nuevo desde la red del hospital para continuar.'],
  'vencida-paciente': ['Su sesión terminó', 'Por seguridad, su sesión se cerró después de 30 minutos sin uso.', 'Inicie sesión de nuevo para continuar. Lo que ya estaba guardado no se perdió.'],
  'ocho-horas': ['Su sesión terminó', 'Por seguridad, toda sesión termina 8 horas después de iniciarse, aunque se esté usando.', 'Inicie sesión de nuevo para continuar.'],
} as const;

type Caso = keyof typeof cases;
const raw = new URLSearchParams(location.search).get('caso') ?? 'fuera';
const caso: Caso = raw in cases ? (raw as Caso) : 'fuera';
const [title, text, help] = cases[caso];
const ended = caso.startsWith('vencida') || caso === 'ocho-horas';

document.title = `${title} · Hospital Callejas`;
$('#titulo').textContent = title;
$('#texto').textContent = text;
$('#ayuda').textContent = help;
show($('#otra-vez'), ended);
show($('#reintentar'), !ended);
show($('#volver-login'), !ended);

// Retrying asks the server again; in the static front the answer is always "still outside".
let tries = 0;
$('#reintentar').addEventListener('click', () => {
  tries += 1;
  $('#aviso').textContent = `Todavía no hay conexión con la red del hospital. Intento ${tries}.`;
});
