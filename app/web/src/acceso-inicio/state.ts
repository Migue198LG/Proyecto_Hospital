// Owner: team front-acceso (UI-C00). Other teams change this file only through a reviewed PR.
// State of the public home: the specialties and, for the one chosen, its next free consultation slots.
export interface FreeSlot {
  startAt: string;
  doctor: string;
}

export interface SpecialtyItem {
  id: number;
  name: string;
  summary: string;
  slots: FreeSlot[] | undefined;
  failed: boolean;
}

export interface HomeState {
  status: 'loading' | 'ready' | 'failed';
  specialties: SpecialtyItem[];
  current: number;
  index: number;
}

export const state: HomeState = { status: 'loading', specialties: [], current: 0, index: 0 };

/** One line under each specialty name. */
export const SUMMARY: Record<string, string> = {
  'Medicina general': 'Consulta general y prevención',
  'Cardiología': 'Corazón y presión arterial',
  'Dermatología': 'Piel, cabello y uñas',
  'Ginecología': 'Salud de la mujer',
  'Nefrología': 'Riñones y vías urinarias',
  'Nutrición': 'Alimentación y peso',
  'Oftalmología': 'Ojos y vista',
  'Oncología': 'Diagnóstico y tratamiento del cáncer',
  'Ortopedia': 'Huesos, articulaciones y lesiones',
  'Pediatría': 'Niñas, niños y adolescentes',
};

export const currentSpecialty = (): SpecialtyItem | undefined => state.specialties.find((s) => s.id === state.current);
