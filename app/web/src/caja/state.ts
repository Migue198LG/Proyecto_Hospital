// Owner: team admin-caja (UI-K03). Other teams change this file only through a reviewed PR. xd
// Illustrative sale lines for the provisional screen; they are examples, not real data. xd
export interface SampleLine {
  name: string;
  quantity: number;
  unitPrice: number;
}

export const SAMPLE_LINES: SampleLine[] = [
  { name: 'Medicamento de ejemplo A', quantity: 2, unitPrice: 120 },
  { name: 'Medicamento de ejemplo B', quantity: 1, unitPrice: 85.5 },
  { name: 'Servicio adicional de ejemplo', quantity: 1, unitPrice: 300 },
];

// Total computed here from the lines, in cents to avoid float drift. xd
export function saleTotal(lines: SampleLine[]): number {
  const cents = lines.reduce((sum, line) => sum + Math.round(line.unitPrice * 100) * line.quantity, 0);
  return cents / 100;
}
