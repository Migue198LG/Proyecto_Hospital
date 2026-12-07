// Owner: team front-acceso (UI-C03). Other teams change this file only through a reviewed PR.
// The cases of «Solo desde la red del hospital» (D-41; D-134) and of an ended session (D-135), chosen by ?caso=.
// No network details, VPN or addresses are ever shown.
export type NetworkCase = 'fuera' | 'salio' | 'vencida-personal' | 'vencida-paciente' | 'ocho-horas';

export interface CaseText {
  title: string;
  text: string;
  help: string;
  ended: boolean;
}

export const CASES: Record<NetworkCase, CaseText> = {
  fuera: {
    title: 'Disponible solo desde la red del hospital',
    text: 'Esta función solo se puede usar desde un equipo conectado a la red del hospital, dentro del hospital.',
    help: 'Cuando esté en el hospital y conectado a su red, vuelva a intentarlo.',
    ended: false,
  },
  salio: {
    title: 'Disponible solo desde la red del hospital',
    text: 'Su sesión se abrió en el hospital, pero el equipo ya no está conectado a su red. Por eso se bloqueó esta función.',
    help: 'Su sesión sigue abierta: en cuanto el equipo vuelva a la red del hospital podrá continuar. No se perdió lo que ya estaba guardado.',
    ended: false,
  },
  'vencida-personal': {
    title: 'Su sesión terminó',
    text: 'Por seguridad, la sesión del personal se cierra después de 15 minutos sin uso.',
    help: 'Inicie sesión de nuevo desde la red del hospital para continuar.',
    ended: true,
  },
  'vencida-paciente': {
    title: 'Su sesión terminó',
    text: 'Por seguridad, su sesión se cerró después de 30 minutos sin uso.',
    help: 'Inicie sesión de nuevo para continuar. Lo que ya estaba guardado no se perdió.',
    ended: true,
  },
  'ocho-horas': {
    title: 'Su sesión terminó',
    text: 'Por seguridad, toda sesión termina 8 horas después de iniciarse, aunque se esté usando.',
    help: 'Inicie sesión de nuevo para continuar.',
    ended: true,
  },
};

const isCase = (value: string): value is NetworkCase => value in CASES;

export function currentCase(): NetworkCase {
  const raw = new URLSearchParams(location.search).get('caso') ?? 'fuera';
  return isCase(raw) ? raw : 'fuera';
}
