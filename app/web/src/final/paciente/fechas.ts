// Spanish date and time formats of the canvas: «jueves 3 de diciembre de 2026», «10:00 a. m.», «$850.00 MXN».

export const DOW = ['domingo', 'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado'];
export const MON = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];

export const cap = (x: string): string => x.charAt(0).toUpperCase() + x.slice(1);
const NB = ' ';

/** Minutes after midnight → «4:00 p. m.» (wraps past midnight for night services). */
export function clock(min: number): string {
  const m = ((min % 1440) + 1440) % 1440;
  const h = Math.floor(m / 60);
  return `${(h % 12) || 12}:${String(m % 60).padStart(2, '0')}${NB}${h < 12 ? `a.${NB}m.` : `p.${NB}m.`}`;
}

/** 'YYYY-MM-DD' → local Date at midnight. */
export function parseDay(key: string): Date {
  const [y, m, d] = key.split('-').map(Number);
  return new Date(y, m - 1, d);
}

export function dayKey(dt: Date): string {
  return `${dt.getFullYear()}-${String(dt.getMonth() + 1).padStart(2, '0')}-${String(dt.getDate()).padStart(2, '0')}`;
}

/** «jueves 3 de diciembre» (with the year when asked). */
export function longDate(dt: Date, year = false): string {
  return `${DOW[dt.getDay()]} ${dt.getDate()} de ${MON[dt.getMonth()]}${year ? ` de ${dt.getFullYear()}` : ''}`;
}

/** ISO date-time → «martes 17 de noviembre, 9:41 a. m.» */
export function stamp(iso: string, year = false): string {
  const dt = new Date(iso);
  return `${longDate(dt, year)}, ${clock(dt.getHours() * 60 + dt.getMinutes())}`;
}

export const range = (start: number, minutes: number): string => `${clock(start)} a ${clock(start + minutes)}`;

export const mxn = (n: number): string => '$' + n.toFixed(2).replace(/\B(?=(\d{3})+(?!\d))/g, ',') + ' MXN';

/** Groups a línea de captura in blocks of four digits. */
export const groups = (ref: string): string => ref.replace(/(\d{4})(?=\d)/g, '$1 ');
