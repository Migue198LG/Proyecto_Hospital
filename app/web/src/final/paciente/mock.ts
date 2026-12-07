// Simulated patient API for the static final front (3rd delivery). Each function answers with the shape the real Express API
// will use, so wiring the back end later replaces this file only. Data are fictional and kept in sessionStorage so the
// flows survive page changes; «Reiniciar datos de ejemplo» in the footer of each page clears them.
// The demonstration clock is fixed: Tuesday, 17 November 2026, 9:30 a.m.
import { dayKey, parseDay } from './fechas';

export const NOW = new Date(2026, 10, 17, 9, 30);
const iso = (y: number, mo: number, d: number, h = 0, mi = 0) => new Date(y, mo - 1, d, h, mi).toISOString();
const delay = (ms = 350) => new Promise((r) => setTimeout(r, ms));
const addH = (isoStr: string, h: number) => new Date(new Date(isoStr).getTime() + h * 3_600_000).toISOString();

// Appointment statuses, as in dbo.estado_cita (D-86; D-81).
export const STATUS: Record<number, string> = {
  1: 'Agendada pendiente de pago', 2: 'Pagada pendiente por atender', 3: 'Cancelada por falta de pago', 4: 'Cancelada por el paciente',
  5: 'Cancelada por el doctor', 6: 'Atendida', 7: 'No acudió', 8: 'Atención incompleta',
};

// ---------- Catalog ----------
export type Shift = 'mat' | 'ves' | 'amb';
export type Doctor = { id: string; name: string; shift: Shift; days: number[]; office: string; minors?: boolean };
export type Specialty = { id: string; name: string; price: number; doctors: Doctor[] };

const LV = [1, 2, 3, 4, 5], LS = [1, 2, 3, 4, 5, 6], MS = [2, 3, 4, 5, 6], LJ = [1, 2, 3, 4];
const D = (id: string, name: string, shift: Shift, days: number[], office: string, minors = false): Doctor => ({ id, name, shift, days, office, minors });
export const SPECIALTIES: Specialty[] = [
  { id: 'car', name: 'Cardiología', price: 850, doctors: [D('trevino', 'Dra. Marisol Treviño Cárdenas', 'mat', LV, '204'), D('ibarra', 'Dr. Joaquín Ibarra Luna', 'ves', LS, '205'), D('prieto', 'Dra. Elena Prieto Garza', 'amb', [2, 3, 4], '206', true), D('arce', 'Dr. Rodolfo Arce Villanueva', 'ves', LV, '207')] },
  { id: 'der', name: 'Dermatología', price: 700, doctors: [D('aranda', 'Dra. Fernanda Aranda Coronado', 'mat', LV, '110'), D('lozano', 'Dr. Mauricio Lozano Trejo', 'ves', LV, '112'), D('barrera', 'Dra. Ximena Barrera Olmos', 'mat', MS, '113', true), D('rangel', 'Dr. Octavio Rangel Sosa', 'ves', LJ, '114')] },
  { id: 'gin', name: 'Ginecología', price: 750, doctors: [D('robles', 'Dra. Patricia Robles Méndez', 'ves', LV, '301'), D('lujan', 'Dra. Adriana Luján Castro', 'mat', LV, '302'), D('villalobos', 'Dr. Fabián Villalobos Duarte', 'mat', LS, '303'), D('montano', 'Dra. Rebeca Montaño Ruiz', 'ves', MS, '304')] },
  { id: 'mge', name: 'Medicina general', price: 500, doctors: [D('salas', 'Dr. Andrés Salas Quiroga', 'mat', LS, '101'), D('ochoa', 'Dra. Inés Ochoa Villar', 'ves', MS, '102'), D('carrillo', 'Dr. Leonel Carrillo Bustos', 'ves', LV, '103'), D('arellano', 'Dra. Jimena Arellano Nava', 'mat', LV, '104')] },
  { id: 'nef', name: 'Nefrología', price: 900, doctors: [D('camacho', 'Dr. Héctor Camacho Ríos', 'mat', [1, 3, 5], '208'), D('esquivel', 'Dra. Paulina Esquivel Roa', 'ves', LV, '209'), D('guerrero', 'Dr. Saúl Guerrero Mata', 'mat', LV, '210'), D('cordero', 'Dra. Noemí Cordero Lugo', 'ves', LJ, '211')] },
  { id: 'nut', name: 'Nutrición', price: 550, doctors: [D('zamora', 'Dra. Daniela Zamora Pineda', 'ves', LV, '120'), D('tapia', 'Dr. Ulises Tapia Meléndez', 'mat', LV, '121', true), D('sepulveda', 'Dra. Mariana Sepúlveda Ortiz', 'mat', MS, '122'), D('fonseca', 'Dr. Abel Fonseca Rivas', 'ves', LJ, '123')] },
  { id: 'oft', name: 'Oftalmología', price: 800, doctors: [D('quintero', 'Dra. Sofía Quintero Lara', 'mat', MS, '115', true), D('alcantara', 'Dr. Germán Alcántara Peña', 'ves', LV, '116'), D('vazquez', 'Dra. Lorena Vázquez Tello', 'mat', LV, '117'), D('zavala', 'Dr. Rubén Zavala Ávila', 'ves', LJ, '118')] },
  { id: 'onc', name: 'Oncología', price: 950, doctors: [D('navarro', 'Dr. Emilio Navarro Fuentes', 'amb', LJ, '310'), D('bermudez', 'Dra. Carolina Bermúdez Sáenz', 'mat', LV, '311'), D('palacios', 'Dr. Ignacio Palacios Rentería', 'ves', LV, '312'), D('escalante', 'Dra. Miriam Escalante Vera', 'mat', [5, 6], '313')] },
  { id: 'ort', name: 'Ortopedia', price: 800, doctors: [D('vega', 'Dr. Tomás Vega Arriaga', 'mat', LJ, '130'), D('galindo', 'Dra. Brenda Galindo Sierra', 'ves', LV, '131', true), D('espinosa', 'Dr. Marcos Espinosa Lira', 'mat', LV, '132'), D('merino', 'Dra. Yolanda Merino Cano', 'ves', MS, '133')] },
  { id: 'ped', name: 'Pediatría', price: 600, doctors: [D('luna', 'Dr. Ramiro Luna Estrada', 'amb', LV, '140'), D('pacheco', 'Dra. Alejandra Pacheco Varela', 'mat', LV, '141'), D('santana', 'Dr. Julio Santana Mejía', 'ves', LV, '142'), D('rosales', 'Dra. Verónica Rosales Guzmán', 'mat', MS, '143')] },
];
export const SHIFT_TEXT: Record<Shift, string> = {
  mat: 'Turno matutino (7:00 a. m. a 2:00 p. m.)',
  ves: 'Turno vespertino (2:00 p. m. a 9:00 p. m.)',
  amb: 'Turnos matutino y vespertino (7:00 a. m. a 9:00 p. m.)',
};
export const specialty = (id: string) => SPECIALTIES.find((e) => e.id === id)!;
export const doctor = (id: string) => SPECIALTIES.flatMap((e) => e.doctors).find((d) => d.id === id)!;
export const specialtyOf = (docId: string) => SPECIALTIES.find((e) => e.doctors.some((d) => d.id === docId))!;

export type ServiceType = { id: string; name: string; desc: string; price: number; area: string };
export const SERVICE_AREAS: { id: string; name: string }[] = [
  { id: 'gen', name: 'Servicios generales' }, { id: 'car', name: 'Cardiología' }, { id: 'der', name: 'Dermatología' }, { id: 'gin', name: 'Ginecología' },
  { id: 'nef', name: 'Nefrología' }, { id: 'nut', name: 'Nutrición' }, { id: 'oft', name: 'Oftalmología' }, { id: 'onc', name: 'Oncología' },
  { id: 'ort', name: 'Ortopedia' }, { id: 'ped', name: 'Pediatría' },
];
const S = (id: string, area: string, name: string, desc: string, price: number): ServiceType => ({ id, area, name, desc, price });
export const SERVICES: ServiceType[] = [
  S('iny', 'gen', 'Inyección', 'Aplicación de un medicamento inyectable.', 120), S('vac', 'gen', 'Vacunación', 'Aplicación de una vacuna.', 180),
  S('cur', 'gen', 'Curación de heridas', 'Limpieza y cubierta de una herida.', 220), S('san', 'gen', 'Análisis de sangre', 'Toma de muestra de sangre para laboratorio.', 280),
  S('ecg', 'car', 'Electrocardiograma', 'Registro de la actividad eléctrica del corazón.', 450), S('eco', 'car', 'Ecocardiograma', 'Ultrasonido del corazón.', 1200),
  S('hol', 'car', 'Monitoreo Holter', 'Colocación de un monitor cardiaco portátil.', 950),
  S('dsc', 'der', 'Dermatoscopia', 'Revisión de lunares y manchas de la piel con lente de aumento.', 400), S('cri', 'der', 'Crioterapia', 'Aplicación de frío para retirar lesiones de la piel.', 650),
  S('bpi', 'der', 'Biopsia de piel', 'Toma de una muestra pequeña de piel.', 1100),
  S('pap', 'gin', 'Toma de muestra de Papanicolaou', 'Toma de muestra del cuello uterino.', 350), S('col', 'gin', 'Colposcopia', 'Revisión del cuello uterino con lente de aumento.', 900),
  S('usp', 'gin', 'Ultrasonido pélvico', 'Ultrasonido de la pelvis.', 750),
  S('fre', 'nef', 'Pruebas de función renal', 'Análisis de sangre para revisar los riñones.', 480), S('ego', 'nef', 'Examen general de orina', 'Entrega y análisis de una muestra de orina.', 150),
  S('o24', 'nef', 'Recolección de orina de veinticuatro horas', 'Entrega del recipiente e indicaciones para recolectar la orina.', 260),
  S('ant', 'nut', 'Valoración antropométrica', 'Medición de peso, estatura y medidas del cuerpo.', 300), S('cco', 'nut', 'Análisis de composición corporal', 'Medición de grasa, músculo y agua del cuerpo.', 420),
  S('cal', 'nut', 'Calorimetría indirecta', 'Medición de la energía que gasta el cuerpo en reposo.', 850),
  S('agu', 'oft', 'Valoración de agudeza visual y refracción', 'Revisión de la vista y de la graduación.', 350), S('ton', 'oft', 'Tonometría', 'Medición de la presión dentro del ojo.', 300),
  S('ffo', 'oft', 'Fotografía de fondo de ojo', 'Fotografía de la parte interna del ojo.', 700),
  S('mtu', 'onc', 'Panel de marcadores tumorales', 'Análisis de sangre de laboratorio.', 1500), S('mbi', 'onc', 'Toma de muestra para biopsia', 'Toma de una muestra de tejido.', 1300),
  S('cat', 'onc', 'Cuidado especializado de catéter', 'Limpieza y revisión de un catéter.', 600),
  S('rad', 'ort', 'Radiografía', 'Imagen de rayos X.', 650), S('fer', 'ort', 'Colocación o retiro de férula', 'Colocación o retiro de una férula.', 400),
  S('yes', 'ort', 'Colocación o retiro de yeso', 'Colocación o retiro de un yeso.', 550),
  S('neb', 'ped', 'Nebulización', 'Aplicación de un medicamento que se inhala.', 200), S('tmp', 'ped', 'Toma de muestra pediátrica', 'Toma de muestra de sangre u orina para niñas y niños.', 250),
];
export const service = (id: string) => SERVICES.find((s) => s.id === id)!;
export const labOf = (svcId: string) => `Laboratorio de ${SERVICE_AREAS.find((a) => a.id === service(svcId).area)!.name}`;

// ---------- Data kept per browser session ----------
export type Person = { id: string; first: string; name: string; birth: string; curp: string; gender: string; kind: 'self' | 'minor' | 'adult18'; relation?: string; linkedAt?: string; endedAt?: string };
export type Appointment = {
  folio: string; personId: string; espId: string; docId: string; day: string; start: number; status: number; price: number;
  createdAt: string; ref?: string; paidAt?: string; free?: { caseId?: string; originFolio: string };
  cancelledAt?: string; reason?: string; prescription?: string; caseId?: string;
};
export type Refund = { id: string; folio: string; origin: 'usted' | 'medico' | 'incompleta'; amount: number; pct: number; requestedAt: string; doneAt?: string; caseId?: string };
export type Case = { id: string; folio: string; declaredAt: string; deadline: string; choice?: 'seguimiento' | 'reembolso'; choiceAt?: string; followFolio?: string; by: 'medico' | 'recepcion' | 'sistema'; reason: string };
export type ServiceItem = { svcId: string; day: string; start: number; state: 'por_realizar' | 'llegada' | 'realizado' | 'no_acudio'; technician?: string; result?: string };
export type Purchase = { folio: string; personId: string; items: ServiceItem[]; total: number; paidAt: string; channel: 'en_linea' | 'caja' };
export type Measure = { value: number; src: 'pac' | 'med'; at: string; ctx: string };
export type Allergy = { id: string; name: string; src: 'pac' | 'med'; at: string; ctx: string; active: boolean; reason?: string };
export type Store = {
  v: number; email: string; phone: string; gender: string; people: Person[]; appointments: Appointment[]; refunds: Refund[]; cases: Case[];
  purchases: Purchase[]; height: Measure[]; weight: Measure[]; allergies: Allergy[]; conditions: { name: string; at: string; ctx: string }[]; seq: number;
  // Health data of each linked minor, reported by the guardian or recorded by the doctor (D-61; D-67).
  kidHealth: Record<string, Health>;
};
export type Health = { height: Measure[]; weight: Measure[]; allergies: Allergy[]; conditions: { name: string; at: string; ctx: string }[] };

const KEY = 'paciente.datos';
const VERSION = 3;
const CARD = 'consulta de Cardiología, Dra. Marisol Treviño Cárdenas';
const PED = 'consulta de Pediatría, Dr. Ramiro Luna Estrada';

function seed(): Store {
  const lucia: Person = { id: 'lucia', first: 'Lucía', name: 'Lucía Hernández Ortega', birth: '1992-03-14', curp: 'HEOL920314MDFRRC08', gender: 'Femenino', kind: 'self' };
  const mateo: Person = { id: 'mateo', first: 'Mateo', name: 'Mateo Hernández Ortega', birth: '2018-06-21', curp: 'HEOM180621HDFRRT03', gender: 'Masculino', kind: 'minor', relation: 'Madre', linkedAt: iso(2026, 9, 1, 10, 5) };
  const valeria: Person = { id: 'valeria', first: 'Valeria', name: 'Valeria Hernández Ortega', birth: '2008-10-09', curp: 'HEOV081009MDFRRL02', gender: 'Femenino', kind: 'adult18', relation: 'Madre', linkedAt: iso(2026, 9, 1, 10, 7) };
  const A = (folio: string, personId: string, docId: string, day: string, start: number, status: number, createdAt: string, extra: Partial<Appointment> = {}): Appointment => ({
    folio, personId, espId: specialtyOf(docId).id, docId, day, start, status, price: extra.free ? 0 : specialtyOf(docId).price, createdAt,
    ref: extra.free ? undefined : '0482' + folio.replace(/\D/g, '').padStart(16, '7').slice(-16), ...extra,
  });
  const appointments: Appointment[] = [
    A('CIT-2026-004812', 'lucia', 'trevino', '2026-12-03', 600, 1, iso(2026, 11, 17, 9, 12)),
    A('CIT-2026-004818', 'lucia', 'lozano', '2026-12-07', 840, 1, iso(2026, 11, 17, 9, 25)),
    A('CIT-2026-004795', 'lucia', 'salas', '2026-11-18', 600, 2, iso(2026, 11, 10, 11, 0), { paidAt: iso(2026, 11, 10, 11, 20) }),
    A('CIT-2026-004801', 'lucia', 'quintero', '2026-12-04', 540, 2, iso(2026, 11, 12, 18, 0), { paidAt: iso(2026, 11, 12, 18, 30) }),
    A('CIT-2026-004701', 'lucia', 'trevino', '2026-10-20', 600, 4, iso(2026, 10, 12, 9, 0), { paidAt: iso(2026, 10, 12, 9, 40), cancelledAt: iso(2026, 10, 15, 9, 10) }),
    A('CIT-2026-004650', 'lucia', 'zamora', '2026-10-12', 960, 6, iso(2026, 10, 5, 12, 0), { paidAt: iso(2026, 10, 5, 12, 30), prescription: 'RCT-2026-002317' }),
    A('CIT-2026-004640', 'lucia', 'robles', '2026-10-08', 960, 3, iso(2026, 10, 1, 8, 0), { cancelledAt: iso(2026, 10, 1, 16, 0) }),
    A('CIT-2026-004920', 'lucia', 'aranda', '2026-11-12', 540, 8, iso(2026, 11, 3, 9, 0), { paidAt: iso(2026, 11, 3, 9, 30), caseId: 'INC-2026-000052' }),
    A('CIT-2026-004951', 'lucia', 'lujan', '2026-11-16', 480, 8, iso(2026, 11, 6, 10, 0), { paidAt: iso(2026, 11, 6, 10, 20), caseId: 'INC-2026-000055' }),
    A('CIT-2026-005130', 'mateo', 'luna', '2026-11-25', 960, 2, iso(2026, 11, 13, 17, 0), { paidAt: iso(2026, 11, 13, 17, 15) }),
    A('CIT-2026-005141', 'mateo', 'prieto', '2026-12-10', 600, 1, iso(2026, 11, 17, 8, 50)),
    A('CIT-2026-005102', 'mateo', 'luna', '2026-11-09', 960, 5, iso(2026, 11, 2, 10, 0), { paidAt: iso(2026, 11, 2, 10, 30), cancelledAt: iso(2026, 11, 6, 12, 30), reason: 'El médico no podrá atender ese día.' }),
    A('CIT-2026-004936', 'mateo', 'pacheco', '2026-11-13', 480, 8, iso(2026, 11, 5, 9, 0), { paidAt: iso(2026, 11, 5, 9, 15), caseId: 'INC-2026-000053' }),
  ];
  return {
    v: VERSION, email: 'lucia.hernandez@correo.com', phone: '55 5555 0142', gender: 'Femenino', people: [lucia, mateo, valeria], appointments,
    refunds: [
      { id: 'REE-2026-000310', folio: 'CIT-2026-004701', origin: 'usted', amount: 850, pct: 100, requestedAt: iso(2026, 10, 15, 9, 10), doneAt: iso(2026, 10, 15, 9, 35) },
      { id: 'REE-2026-000355', folio: 'CIT-2026-005102', origin: 'medico', amount: 600, pct: 100, requestedAt: iso(2026, 11, 6, 12, 30), doneAt: iso(2026, 11, 6, 12, 55) },
      { id: 'REE-2026-000362', folio: 'CIT-2026-004920', origin: 'incompleta', amount: 700, pct: 100, requestedAt: iso(2026, 11, 12, 13, 20), caseId: 'INC-2026-000052' },
    ],
    cases: [
      { id: 'INC-2026-000052', folio: 'CIT-2026-004920', declaredAt: iso(2026, 11, 12, 11, 0), deadline: iso(2026, 11, 14, 11, 0), choice: 'reembolso', choiceAt: iso(2026, 11, 12, 13, 20), by: 'medico', reason: 'Indisposición de la médica durante la consulta.' },
      { id: 'INC-2026-000055', folio: 'CIT-2026-004951', declaredAt: iso(2026, 11, 16, 9, 10), deadline: iso(2026, 11, 18, 9, 10), by: 'medico', reason: 'Emergencia en el hospital durante la consulta.' },
      { id: 'INC-2026-000053', folio: 'CIT-2026-004936', declaredAt: iso(2026, 11, 13, 9, 0), deadline: iso(2026, 11, 15, 9, 0), by: 'recepcion', reason: 'Sismo: se evacuó el hospital durante la consulta.' },
    ],
    purchases: [
      { folio: 'SRV-2026-000790', personId: 'lucia', total: 730, paidAt: iso(2026, 11, 5, 18, 10), channel: 'en_linea', items: [
        { svcId: 'san', day: '2026-11-10', start: 480, state: 'realizado', technician: 'Téc. Ana Ruiz Becerra', result: 'Biometría hemática dentro de los valores de referencia. Glucosa en ayuno: 92 mg/dL.' },
        { svcId: 'ecg', day: '2026-11-24', start: 600, state: 'por_realizar' },
      ] },
      { folio: 'SRV-2026-000801', personId: 'mateo', total: 200, paidAt: iso(2026, 11, 12, 10, 0), channel: 'caja', items: [
        { svcId: 'neb', day: '2026-11-14', start: 960, state: 'no_acudio' },
      ] },
    ],
    height: [{ value: 163, src: 'med', at: iso(2026, 11, 5, 11, 0), ctx: CARD }, { value: 163, src: 'pac', at: iso(2026, 9, 1, 10, 0), ctx: 'al registrarse' }],
    weight: [{ value: 64.0, src: 'med', at: iso(2026, 11, 5, 11, 0), ctx: CARD }, { value: 64.5, src: 'pac', at: iso(2026, 9, 1, 10, 0), ctx: 'al registrarse' }],
    allergies: [
      { id: 'a1', name: 'Penicilina', src: 'pac', at: iso(2026, 9, 1, 10, 0), ctx: 'al registrarse', active: true },
      { id: 'a2', name: 'Látex', src: 'pac', at: iso(2026, 11, 13, 10, 0), ctx: 'desde Mis datos', active: true },
      { id: 'a3', name: 'Mariscos', src: 'med', at: iso(2026, 11, 5, 11, 0), ctx: CARD, active: true },
    ],
    conditions: [{ name: 'Hipertensión arterial', at: iso(2026, 11, 5, 11, 0), ctx: CARD }, { name: 'Migraña', at: iso(2025, 3, 12, 12, 0), ctx: 'consulta de Medicina general, Dr. Andrés Salas Quiroga' }],
    seq: 0,
    kidHealth: {
      mateo: {
        height: [{ value: 128, src: 'med', at: iso(2026, 10, 14, 16, 0), ctx: PED }, { value: 126, src: 'pac', at: iso(2026, 9, 2, 10, 0), ctx: 'desde Mis menores' }],
        weight: [{ value: 26.0, src: 'med', at: iso(2026, 10, 14, 16, 0), ctx: PED }, { value: 25.5, src: 'pac', at: iso(2026, 9, 2, 10, 0), ctx: 'desde Mis menores' }],
        allergies: [
          { id: 'k1', name: 'Amoxicilina', src: 'pac', at: iso(2026, 9, 2, 10, 0), ctx: 'desde Mis menores', active: true },
          { id: 'k2', name: 'Polen', src: 'med', at: iso(2026, 10, 14, 16, 0), ctx: PED, active: true },
        ],
        conditions: [{ name: 'Asma leve', at: iso(2026, 10, 14, 16, 0), ctx: PED }],
      },
      valeria: {
        height: [{ value: 162, src: 'med', at: iso(2026, 8, 20, 10, 0), ctx: 'consulta de Medicina general, Dr. Andrés Salas Quiroga' }],
        weight: [{ value: 55.0, src: 'med', at: iso(2026, 8, 20, 10, 0), ctx: 'consulta de Medicina general, Dr. Andrés Salas Quiroga' }],
        allergies: [], conditions: [],
      },
    },
  };
}

let cache: Store | null = null;
function db(): Store {
  if (cache) return cache;
  try {
    const raw = sessionStorage.getItem(KEY);
    const parsed = raw ? (JSON.parse(raw) as Store) : null;
    cache = parsed && parsed.v === VERSION ? parsed : seed();
  } catch {
    cache = seed();
  }
  expirePending(cache);
  return cache;
}
function save(): void {
  sessionStorage.setItem(KEY, JSON.stringify(cache));
}
export function resetDemo(): void {
  sessionStorage.removeItem(KEY);
  cache = null;
}
const nextFolio = (prefix: string, base: number) => {
  const s = db();
  s.seq += 1;
  return `${prefix}-2026-${String(base + s.seq).padStart(6, '0')}`;
};

// A consultation not paid within 8 hours is cancelled for lack of payment and its slot is freed (D-24).
function expirePending(s: Store): void {
  for (const a of s.appointments) if (a.status === 1 && new Date(payBy(a)) <= NOW) { a.status = 3; a.cancelledAt = payBy(a); }
}
export const payBy = (a: Appointment) => addH(a.createdAt, 8);
export const startOf = (a: { day: string; start: number }) => { const d = parseDay(a.day); d.setMinutes(a.start); return d; };
export const hoursBefore = (a: Appointment) => (startOf(a).getTime() - NOW.getTime()) / 3_600_000;

// ---------- Reads ----------
export const ageOf = (p: Person) => { const b = parseDay(p.birth); let y = NOW.getFullYear() - b.getFullYear(); if (NOW < new Date(NOW.getFullYear(), b.getMonth(), b.getDate())) y--; return y; };
export async function me() { await delay(150); const s = db(); return { person: s.people[0], email: s.email, phone: s.phone, gender: s.gender }; }
export function peopleNow(): Person[] { return db().people.filter((p) => !p.endedAt); }
export function personById(id: string) { return db().people.find((p) => p.id === id)!; }
export const hasMinors = () => db().people.some((p) => p.kind !== 'self' && !p.endedAt);
export async function appointments() { await delay(); return [...db().appointments]; }
export function appointmentNow(folio: string) { return db().appointments.find((a) => a.folio === folio) ?? null; }
export async function refunds() { await delay(); return [...db().refunds]; }
export const refundOf = (folio: string) => db().refunds.find((r) => r.folio === folio) ?? null;
export async function cases() { await delay(150); return [...db().cases]; }
export const caseById = (id: string) => db().cases.find((c) => c.id === id) ?? null;
export async function purchases() { await delay(); return [...db().purchases]; }
export const purchaseNow = (folio: string) => db().purchases.find((p) => p.folio === folio) ?? null;
// The refund moves from «En proceso» to «Reembolso realizado» a few seconds after it is requested (simulated, D-38).
export function refundDone(r: Refund): boolean {
  if (r.doneAt) return true;
  if (Date.now() - Number(sessionStorage.getItem(`ree.${r.id}`) ?? 0) > 20_000 && sessionStorage.getItem(`ree.${r.id}`)) { r.doneAt = addH(r.requestedAt, 0.4); save(); return true; }
  return false;
}

// ---------- Doctor availability (working schedule minus booked appointments, D-132) ----------
const SHIFT_START: Record<Shift, number[]> = { mat: [420], ves: [840], amb: [420, 840] };
const CONSULT = 120;
function hash(s: string): number { let h = 0; for (const c of s) h = (h * 31 + c.charCodeAt(0)) >>> 0; return h; }
/** Starts (minutes) of free 2-hour consultations for a doctor on a day, from 48 hours ahead up to 3 months (D-74). */
export function freeStarts(docId: string, key: string, opts: { minHours?: number; maxMonths?: number } = {}): { starts: number[]; reason: string } {
  const doc = doctor(docId);
  const dt = parseDay(key);
  const min = new Date(NOW.getTime() + (opts.minHours ?? 48) * 3_600_000);
  const max = new Date(NOW); max.setMonth(max.getMonth() + (opts.maxMonths ?? 3));
  const endOfDay = new Date(dt); endOfDay.setHours(23, 59);
  if (endOfDay < min) return { starts: [], reason: 'faltan menos de 48 horas' };
  if (dt > max) return { starts: [], reason: 'más de 3 meses de anticipación' };
  if (!doc.days.includes(dt.getDay())) return { starts: [], reason: 'el médico no atiende ese día' };
  const busy = db().appointments.filter((a) => a.docId === docId && a.day === key && (a.status === 1 || a.status === 2)).map((a) => [a.start, a.start + CONSULT]);
  // Fictional bookings of other patients, fixed per doctor and day so the calendar looks the same on every visit.
  const h = hash(docId + key);
  for (const base of SHIFT_START[doc.shift]) { if (h % 3 === 0) busy.push([base, base + 240]); if (h % 5 === 1) busy.push([base + 240, base + 360]); if (h % 7 === 2) busy.push([base, base + 420]); }
  const starts: number[] = [];
  for (const base of SHIFT_START[doc.shift]) {
    for (let t = base; t + CONSULT <= base + 420; t += 30) {
      const at = new Date(dt); at.setMinutes(t);
      if (at < min) continue;
      if (busy.some(([b, e]) => t < e && t + CONSULT > b)) continue;
      starts.push(t);
    }
  }
  return { starts, reason: starts.length ? '' : 'ya no hay lugar' };
}
export function nextFree(docId: string): string | null {
  const d = new Date(NOW);
  for (let i = 0; i < 100; i++) { d.setDate(d.getDate() + 1); const k = dayKey(d); if (freeStarts(docId, k).starts.length) return k; }
  return null;
}

// ---------- Booking and payment ----------
export type BookResult = { ok: true; folio: string } | { ok: false; error: 'horario_ocupado' | 'pendiente_mismo_medico' | 'traslape' | 'falla' };
// POST /api/appointments: the server checks the slot again under lock; one unpaid appointment per patient and doctor (RN-03).
export async function book(input: { personId: string; docId: string; day: string; start: number; caseId?: string }): Promise<BookResult> {
  await delay(600);
  const s = db();
  if (!input.caseId && s.appointments.some((a) => a.personId === input.personId && a.docId === input.docId && a.status === 1)) return { ok: false, error: 'pendiente_mismo_medico' };
  if (!freeStarts(input.docId, input.day).starts.includes(input.start)) return { ok: false, error: 'horario_ocupado' };
  if (s.appointments.some((a) => a.personId === input.personId && a.day === input.day && (a.status === 1 || a.status === 2) && input.start < a.start + CONSULT && input.start + CONSULT > a.start)) return { ok: false, error: 'traslape' };
  const folio = nextFolio('CIT', 5200);
  const c = input.caseId ? caseById(input.caseId) : null;
  const espId = specialtyOf(input.docId).id;
  s.appointments.push({
    folio, personId: input.personId, espId, docId: input.docId, day: input.day, start: input.start, createdAt: NOW.toISOString(),
    // The free follow-up of an incomplete consultation is born «Pagada pendiente por atender», with no payment (D-80).
    status: c ? 2 : 1, price: c ? 0 : specialty(espId).price, ref: c ? undefined : '0482' + String(hash(folio)).padStart(16, '3').slice(-16),
    free: c ? { caseId: c.id, originFolio: c.folio } : undefined,
  });
  if (c) { c.choice = 'seguimiento'; c.choiceAt = NOW.toISOString(); c.followFolio = folio; }
  save();
  return { ok: true, folio };
}

export type PayResult = { ok: true; paidAt: string } | { ok: false; error: 'rechazado' | 'vencida' | 'sin_respuesta' };
// POST /api/appointments/:folio/payment (simulated, D-38). A rejected payment records nothing (D-138).
export async function payAppointment(folio: string, outcome: 'aprobado' | 'rechazado'): Promise<PayResult> {
  await delay(1100);
  const a = appointmentNow(folio);
  if (!a || a.status === 3) return { ok: false, error: 'vencida' };
  if (outcome === 'rechazado') return { ok: false, error: 'rechazado' };
  if (a.status === 1) { a.status = 2; a.paidAt = NOW.toISOString(); save(); }
  return { ok: true, paidAt: a.paidAt! };
}

// ---------- Cancellation (D-36: 100% from 48 h, 50% from 24 h, 0% under 24 h; unpaid: no refund) ----------
export function refundPct(a: Appointment): number {
  if (a.status !== 2 || a.price === 0) return 0;
  const h = hoursBefore(a);
  return h >= 48 ? 100 : h >= 24 ? 50 : 0;
}
export type CancelResult = { ok: true; refund: Refund | null } | { ok: false; error: 'ya_empezo' | 'no_cancelable' };
export async function cancelAppointment(folio: string): Promise<CancelResult> {
  await delay(700);
  const s = db();
  const a = appointmentNow(folio);
  if (!a || (a.status !== 1 && a.status !== 2)) return { ok: false, error: 'no_cancelable' };
  if (hoursBefore(a) <= 0) return { ok: false, error: 'ya_empezo' };
  const pct = refundPct(a);
  a.status = 4;
  a.cancelledAt = NOW.toISOString();
  let r: Refund | null = null;
  if (pct > 0) {
    r = { id: nextFolio('REE', 400), folio, origin: 'usted', amount: (a.price * pct) / 100, pct, requestedAt: NOW.toISOString() };
    s.refunds.unshift(r);
    sessionStorage.setItem(`ree.${r.id}`, String(Date.now()));
  }
  save();
  return { ok: true, refund: r };
}

// ---------- Incomplete consultation (D-57; D-79; D-80) ----------
export async function chooseRefund(caseId: string): Promise<{ ok: boolean }> {
  await delay(700);
  const s = db();
  const c = caseById(caseId);
  if (!c || c.choice) return { ok: false };
  const a = appointmentNow(c.folio)!;
  c.choice = 'reembolso';
  c.choiceAt = NOW.toISOString();
  const r: Refund = { id: nextFolio('REE', 400), folio: a.folio, origin: 'incompleta', amount: a.price, pct: 100, requestedAt: NOW.toISOString(), caseId };
  s.refunds.unshift(r);
  sessionStorage.setItem(`ree.${r.id}`, String(Date.now()));
  save();
  return { ok: true };
}

// ---------- Services (D-83: paid when bought, any hour from the next 30-minute slot, up to 3 months) ----------
export type BuyResult = { ok: true; folio: string } | { ok: false; error: 'rechazado' | 'sin_respuesta' };
export async function buyServices(personId: string, items: { svcId: string; day: string; start: number }[], outcome: 'aprobado' | 'rechazado'): Promise<BuyResult> {
  await delay(1100);
  if (outcome === 'rechazado') return { ok: false, error: 'rechazado' }; // nothing is created (D-138)
  const folio = nextFolio('SRV', 900);
  db().purchases.unshift({ folio, personId, channel: 'en_linea', paidAt: NOW.toISOString(), total: items.reduce((t, i) => t + service(i.svcId).price, 0), items: items.map((i) => ({ ...i, state: 'por_realizar' })) });
  save();
  return { ok: true, folio };
}
export function firstServiceSlot(): Date { const d = new Date(NOW); d.setSeconds(0, 0); d.setMinutes(Math.floor(d.getMinutes() / 30) * 30 + 30); return d; }

// ---------- Profile and health (D-61; D-64; D-66) ----------
// The patient's own data live at the top of the store; a minor's in kidHealth. A guardian reports for a minor only while
// the link is active and the minor is under 18 (D-67); an adult former minor is read-only.
function hOf(personId: string): Health {
  const s = db();
  if (personId === s.people[0].id) return s;
  return (s.kidHealth[personId] ??= { height: [], weight: [], allergies: [], conditions: [] });
}
const ctxOf = (personId: string) => (personId === db().people[0].id ? 'desde Mis datos' : 'desde Mis menores');
export async function health(personId = 'lucia'): Promise<Health> { await delay(200); const h = hOf(personId); return { height: h.height, weight: h.weight, allergies: h.allergies.filter((a) => a.active), conditions: h.conditions }; }
export async function saveMeasure(kind: 'height' | 'weight', value: number, personId = 'lucia') { await delay(); hOf(personId)[kind].unshift({ value, src: 'pac', at: NOW.toISOString(), ctx: ctxOf(personId) }); save(); }
export async function addAllergy(name: string, personId = 'lucia') { await delay(); hOf(personId).allergies.push({ id: 'n' + Date.now(), name, src: 'pac', at: NOW.toISOString(), ctx: ctxOf(personId), active: true }); save(); }
export async function withdrawAllergy(id: string, reason: string, personId = 'lucia') { await delay(); const a = hOf(personId).allergies.find((x) => x.id === id); if (a) { a.active = false; a.reason = reason; } save(); }
export async function saveContact(phone: string, gender: string) { await delay(); const s = db(); s.phone = phone; s.gender = gender; s.people[0].gender = gender; save(); }
const DEMO_PASSWORD = 'demo-hospital-2026';
export async function changeEmail(newEmail: string, current: string): Promise<{ ok: true } | { ok: false; error: 'clave' | 'correo_registrado' }> {
  await delay();
  if (current !== DEMO_PASSWORD) return { ok: false, error: 'clave' };
  if (['javier.morales@correo.com', 'rodrigo.paredes@correo.com'].includes(newEmail)) return { ok: false, error: 'correo_registrado' };
  db().email = newEmail; save();
  return { ok: true };
}
export async function changePassword(current: string): Promise<{ ok: boolean }> { await delay(); return { ok: current === DEMO_PASSWORD }; }

// ---------- Minors (D-34; D-67; D-133): add or link by CURP, unlink only by the guardian ----------
export type LinkResult = { ok: true; person: Person; created: boolean } | { ok: false; error: 'mayor_de_edad' | 'otro_tutor' | 'ya_vinculado' | 'datos_distintos' };
const OTHER_RECORDS: Record<string, { name: string; birth: string; gender: string; guardian: 'otro' | 'anterior' | 'ninguno' }> = {
  // A minor registered by reception whom this account once guarded: relinking is allowed (D-133).
  HEOD120305HDFRRN04: { name: 'Diego Hernández Ortega', birth: '2012-03-05', gender: 'Masculino', guardian: 'anterior' },
  // A minor with an active link to another guardian.
  RUAS150808MDFZRF07: { name: 'Sofía Ruiz Arriaga', birth: '2015-08-08', gender: 'Femenino', guardian: 'otro' },
};
export async function linkMinor(input: { curp: string; names: string; last1: string; last2: string; birth: string; gender: string; relation: string }): Promise<LinkResult> {
  await delay(700);
  const s = db();
  const curp = input.curp.trim().toUpperCase();
  const age = ageOf({ birth: input.birth } as Person);
  if (age >= 18) return { ok: false, error: 'mayor_de_edad' };
  const mine = s.people.find((p) => p.curp === curp);
  if (mine && !mine.endedAt) return { ok: false, error: 'ya_vinculado' };
  const other = OTHER_RECORDS[curp];
  if (other?.guardian === 'otro') return { ok: false, error: 'otro_tutor' };
  const name = [input.names, input.last1, input.last2].map((x) => x.trim()).filter(Boolean).join(' ');
  if (mine) { mine.endedAt = undefined; mine.relation = input.relation; mine.linkedAt = NOW.toISOString(); save(); return { ok: true, person: mine, created: false }; }
  if (other && (other.birth !== input.birth)) return { ok: false, error: 'datos_distintos' };
  const p: Person = { id: 'm' + Date.now(), first: input.names.trim().split(' ')[0], name: other ? other.name : name, birth: input.birth, curp, gender: other ? other.gender : input.gender, kind: 'minor', relation: input.relation, linkedAt: NOW.toISOString() };
  s.people.push(p);
  save();
  return { ok: true, person: p, created: !other };
}
export async function unlinkMinor(id: string): Promise<{ ok: boolean }> {
  await delay(600);
  const p = db().people.find((x) => x.id === id);
  if (!p || p.kind === 'self') return { ok: false };
  p.endedAt = NOW.toISOString();
  save();
  return { ok: true };
}
export const formerMinors = () => db().people.filter((p) => p.kind !== 'self' && p.endedAt);
