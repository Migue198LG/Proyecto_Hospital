// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Every date, time and amount the person sees is formatted here, in hospital time. xd
const TIME_ZONE = 'America/Mexico_City';
const WEEKDAYS = ['Domingo', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado'];
const MONTHS = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

interface HospitalParts {
  year: number;
  month: number;
  day: number;
  hour: number;
  minute: number;
}

// Reads an ISO date-time in hospital time, whatever the laptop's time zone is. xd
function hospitalParts(iso: string): HospitalParts {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: TIME_ZONE,
    year: 'numeric',
    month: 'numeric',
    day: 'numeric',
    hour: 'numeric',
    minute: 'numeric',
    hourCycle: 'h23',
  }).formatToParts(new Date(iso));
  const get = (type: Intl.DateTimeFormatPartTypes): number =>
    Number(parts.find((part) => part.type === type)?.value);
  return { year: get('year'), month: get('month'), day: get('day'), hour: get('hour'), minute: get('minute') };
}

// '2026-12-01T09:00:00-06:00' -> '9:00 a. m.'; noon -> '12:00 p. m.' xd
export function formatTime(iso: string): string {
  const { hour, minute } = hospitalParts(iso);
  const period = hour < 12 ? 'a. m.' : 'p. m.';
  return `${hour % 12 || 12}:${String(minute).padStart(2, '0')} ${period}`;
}

// '2026-11-05T10:00:00-06:00' -> 'Jueves 5 de noviembre de 2026' xd
export function formatDate(iso: string): string {
  const { year, month, day } = hospitalParts(iso);
  const weekday = new Date(Date.UTC(year, month - 1, day)).getUTCDay();
  return `${WEEKDAYS[weekday]} ${day} de ${MONTHS[month - 1]} de ${year}`;
}

// '1990-05-15' (a date without time) -> '15 de mayo de 1990' xd
export function formatBirthDate(date: string): string {
  const [year, month, day] = date.split('-').map(Number);
  return `${day} de ${MONTHS[month - 1]} de ${year}`;
}

// 850 -> '$850.00 MXN' xd
export function formatMoney(amount: number): string {
  const text = new Intl.NumberFormat('es-MX', { style: 'currency', currency: 'MXN' }).format(amount);
  return `${text} MXN`;
}

// The calendar day in hospital time as 'YYYY-MM-DD' (for date queries); without an argument, today
export function hospitalDay(iso: string = new Date().toISOString()): string {
  const { year, month, day } = hospitalParts(iso);
  return `${year}-${String(month).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
}

// Minutes after midnight in hospital time: '2026-12-01T09:30:00-06:00' -> 570
export function hospitalMinutes(iso: string): number {
  const { hour, minute } = hospitalParts(iso);
  return hour * 60 + minute;
}

// 'YYYY-MM-DD' -> 'Jueves 5 de noviembre de 2026'
export const formatDay = (day: string): string => formatDate(`${day}T12:00:00-06:00`);

// 'Jueves 5 de noviembre de 2026, 9:00 a. m.'
export const formatDateTime = (iso: string): string => `${formatDate(iso)}, ${formatTime(iso)}`;

// A línea de captura in blocks of four digits.
export const formatReference = (ref: string): string => ref.replace(/(\d{4})(?=\d)/g, '$1 ');
