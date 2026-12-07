// Simulated doctor API for the static final front (3rd delivery), from the approved «Médico» canvas.
// Each function answers with the shape the real Express API will use, so wiring the back end later replaces only this file.
// All data are fictional. They live in sessionStorage so a change (closing a consultation, a request) survives page changes.

export const NOW = new Date(2026, 10, 17, 10, 2); // demo clock: martes 17 de noviembre de 2026, 10:02 a. m.
const KEY = 'medico.datos';
const VERSION = 1;
const delay = (ms = 350) => new Promise((r) => setTimeout(r, ms));

export const STATUS: Record<number, string> = {
  1: 'Agendada pendiente de pago', 2: 'Pagada pendiente por atender', 3: 'Cancelada por falta de pago', 4: 'Cancelada por el paciente',
  5: 'Cancelada por el doctor', 6: 'Atendida', 7: 'No acudió', 8: 'Atención incompleta',
};

export type Doctor = {
  id: string; name: string; specialty: string; room: string; curp: string; license: string; employee: string; minors: boolean;
  since: string; email: string; phone: string;
};
export type Patient = { id: string; name: string; birth: string; gender: 'Femenino' | 'Masculino'; conditions: string; selfAllergy: string; selfBody: string };
export type ClinicalEntry = { text: string; when: string };
export type Draft = { weight: string; height: string; allergy: string; findings: string; dx: string; tx: string; meds: { med: string; ind: string }[]; svcs: { svc: string; ind: string }[]; obs: string; result: string };
export type Consult =
  | { state: 'progress'; startedAt: string; rev: number; savedAt: string; draft: Draft }
  | { state: 'closed'; startedAt: string; closedAt: string; rx: string }
  | { state: 'incomplete'; startedAt: string | null; at: string; by: 'doctor' | 'system' | 'reception'; reason: string; care: 'none' | 'partial' };
export type CancelRequest = { sentAt: string; reason: string; decision: 'pendiente' | 'aprobada' | 'rechazada'; decidedAt?: string; by?: string; rejectReason?: string };
export type Appointment = {
  folio: string; patientId: string; start: string; status: number; free: boolean; replaces?: string;
  checkIn: { at: string; by: string; idDoc: string } | null; consult: Consult | null; request: CancelRequest | null;
  log: { id: string; at: string; status: number }[];
};
export type Prescription = {
  folio: string; cita: string; patientId: string; issuedAt: string; weight: string; height: string; dx: string; tx: string;
  meds: string[]; svcs: string[]; obs: string; result: string;
};
/** A previous consultation of the patient with any doctor; the prescription comes only when this doctor issued it (D-142). */
export type HistoryItem = { date: string; specialty: string; doctor: string; cita: string; rx: string | null };
export type ServiceResult = { folio: string; name: string; at: string; minutes: number; lab: string; tech: string; values: string[] };
/** Appointments of the patient with other doctors, for the log (D-114): no diagnosis travels with them. */
export type ForeignAppointment = { folio: string; patientId: string; start: string; doctor: string; specialty: string; price: number; log: { id: string; at: string; status: number }[] };

type Data = {
  v: number; doctor: Doctor; patients: Patient[]; appointments: Appointment[]; prescriptions: Prescription[];
  clinical: Record<string, { allergy: ClinicalEntry[]; body: ClinicalEntry[] }>;
  history: Record<string, HistoryItem[]>; results: Record<string, ServiceResult[]>; foreign: ForeignAppointment[];
  nextRx: number; nextLog: number; password: string;
};

export const PRICE = 850; // Cardiología (same price as the patient portal)

const P = (id: string, name: string, birth: string, gender: Patient['gender'], conditions = 'Sin padecimientos registrados.', selfAllergy = 'Sin alergias reportadas', selfBody = 'Sin reportar'): Patient =>
  ({ id, name, birth, gender, conditions, selfAllergy, selfBody });
const empty = (): Draft => ({ weight: '', height: '', allergy: '', findings: '', dx: '', tx: '', meds: [], svcs: [], obs: '', result: '' });
let logSeq = 7000;
const L = (at: string, status: number) => ({ id: `BEC-${String(++logSeq).padStart(7, '0')}`, at, status });
type ApptExtra = Partial<Pick<Appointment, 'free' | 'replaces' | 'checkIn' | 'consult' | 'request'>> & { log?: Appointment['log'] };
const A = (folio: string, patientId: string, start: string, status: number, created: string, paid: string | null, extra: ApptExtra = {}): Appointment => {
  // A free follow-up or replacement is born paid (status 2), with no status-1 entry.
  const log = extra.free ? [...(extra.log ?? [])] : [L(created, 1), ...(paid ? [L(paid, 2)] : []), ...(extra.log ?? [])];
  return { folio, patientId, start, status, free: false, checkIn: null, consult: null, request: null, ...extra, log };
};
const closed = (startedAt: string, closedAt: string, rx: string): Consult => ({ state: 'closed', startedAt, closedAt, rx });

function seed(): Data {
  logSeq = 7000;
  const doctor: Doctor = {
    id: 'DOC-CAR-00001', name: 'Dra. Marisol Treviño Cárdenas', specialty: 'Cardiología', room: '204', curp: 'TECM840312MNLRRR04', license: '7654321',
    employee: 'EMP-00102', minors: false, since: '2026-08-03', email: 'marisol.trevino@correo.com', phone: '55 5555 0110',
  };
  const patients = [
    P('2391', 'Lucía Hernández Ortega', '1992-03-14', 'Femenino', 'Sin padecimientos registrados.', 'Penicilina', '1.63 m y 64.5 kg'),
    P('1203', 'Alberto Cisneros Mora', '1956-02-19', 'Masculino', 'Arritmia en estudio, registrada en la consulta del jueves 14 de mayo de 2026.', 'Sin alergias reportadas', '1.70 m y 78.0 kg'),
    P('1844', 'Héctor Fuentes Arreola', '1965-06-02', 'Masculino', 'Hipertensión arterial sistémica.'),
    P('2410', 'Martha Lozano Ibarra', '1979-09-21', 'Femenino'),
    P('2077', 'Pablo Garza Medina', '1979-01-30', 'Masculino'),
    P('2155', 'Gerardo Salinas Robles', '1988-11-11', 'Masculino'),
    P('1990', 'Rosa Méndez Aguilar', '1968-04-05', 'Femenino'),
    P('2208', 'Jorge Ibarra Solís', '1971-07-17', 'Masculino'),
    P('1702', 'Teresa Galindo Ruiz', '1960-12-01', 'Femenino', 'Insuficiencia cardiaca leve, estable.'),
    P('2333', 'Manuel Ávila Romero', '1983-05-09', 'Masculino'),
    P('2350', 'Raúl Torres Vega', '1975-02-25', 'Masculino'),
    P('2372', 'Sandra Reyes Molina', '1990-08-14', 'Femenino'),
    P('2120', 'Leticia Barrón Aguirre', '1972-10-03', 'Femenino'),
  ];
  const albertoDraft: Draft = { ...empty(), weight: '79.0', height: '1.70', findings: 'Ritmo cardiaco irregular a la auscultación; presión arterial de 128/82 mmHg.' };
  const appointments: Appointment[] = [
    // Today, martes 17 de noviembre
    A('CIT-2026-004731', '1844', '2026-11-17T08:00', 6, '2026-11-09T10:00', '2026-11-09T10:20', {
      checkIn: { at: '2026-11-17T07:51', by: 'Carmen Aguilar Ponce', idDoc: 'INE' }, consult: closed('2026-11-17T08:04', '2026-11-17T09:56', 'RCT-2026-002296'), log: [L('2026-11-17T09:56', 6)] }),
    A('CIT-2026-004790', '2391', '2026-11-17T10:00', 2, '2026-11-10T18:02', '2026-11-10T18:30', { checkIn: { at: '2026-11-17T09:52', by: 'Carmen Aguilar Ponce', idDoc: 'INE' } }),
    A('CIT-2026-004840', '2410', '2026-11-17T12:00', 2, '2026-11-11T09:00', '2026-11-11T09:12', {
      request: { sentAt: '2026-11-17T07:42', reason: 'Tengo una junta médica del hospital a esa hora.', decision: 'pendiente' } }),
    // Por cerrar: started yesterday, the 24-hour window ends today at 12:00 p. m.
    A('CIT-2026-004749', '1203', '2026-11-16T12:00', 2, '2026-11-06T17:40', '2026-11-06T18:12', {
      checkIn: { at: '2026-11-16T11:50', by: 'Carmen Aguilar Ponce', idDoc: 'INE' },
      consult: { state: 'progress', startedAt: '2026-11-16T12:03', rev: 4, savedAt: '2026-11-16T13:52', draft: albertoDraft } }),
    // Earlier days
    A('CIT-2026-004709', '2077', '2026-11-16T08:00', 6, '2026-11-05T12:00', '2026-11-05T12:30', {
      checkIn: { at: '2026-11-16T07:55', by: 'Carmen Aguilar Ponce', idDoc: 'Pasaporte' }, consult: closed('2026-11-16T08:02', '2026-11-16T09:47', 'RCT-2026-002281'),
      request: { sentAt: '2026-11-13T09:20', reason: 'Trámite personal a primera hora.', decision: 'rechazada', decidedAt: '2026-11-13T09:45', by: 'Carmen Aguilar Ponce (REC-00001)', rejectReason: 'El trámite personal no justifica cancelar la cita del paciente.' },
      log: [L('2026-11-16T09:47', 6)] }),
    A('CIT-2026-004663', '2155', '2026-11-13T10:00', 7, '2026-11-04T08:00', '2026-11-04T08:40', { log: [L('2026-11-13T10:15', 7)] }),
    A('CIT-2026-004655', '1990', '2026-11-12T10:00', 6, '2026-11-02T16:00', '2026-11-02T16:30', {
      checkIn: { at: '2026-11-12T09:50', by: 'Carmen Aguilar Ponce', idDoc: 'INE' }, consult: closed('2026-11-12T10:05', '2026-11-12T11:40', 'RCT-2026-002264'), log: [L('2026-11-12T11:40', 6)] }),
    A('CIT-2026-004610', '2208', '2026-11-10T08:00', 8, '2026-11-01T09:00', '2026-11-01T09:15', {
      checkIn: { at: '2026-11-10T07:52', by: 'Carmen Aguilar Ponce', idDoc: 'INE' },
      consult: { state: 'incomplete', startedAt: '2026-11-10T08:03', at: '2026-11-10T08:40', by: 'doctor', reason: 'Falla eléctrica en el consultorio durante la consulta.', care: 'partial' },
      log: [L('2026-11-10T08:40', 8)] }),
    A('CIT-2026-004588', '1702', '2026-11-09T12:00', 6, '2026-10-30T11:00', '2026-10-30T11:20', {
      checkIn: { at: '2026-11-09T11:48', by: 'Carmen Aguilar Ponce', idDoc: 'INE' }, consult: closed('2026-11-09T12:02', '2026-11-09T13:35', 'RCT-2026-002230'), log: [L('2026-11-09T13:35', 6)] }),
    A('CIT-2026-004633', '2120', '2026-11-02T10:00', 5, '2026-10-26T10:00', '2026-10-26T10:30', {
      request: { sentAt: '2026-10-30T13:15', reason: 'Curso de actualización en cardiología ese día.', decision: 'aprobada', decidedAt: '2026-10-30T14:02', by: 'Carmen Aguilar Ponce (REC-00001)' },
      log: [L('2026-10-30T14:02', 5)] }),
    A('CIT-2026-002145', '1203', '2026-05-14T10:00', 6, '2026-05-06T09:00', '2026-05-06T09:15', {
      checkIn: { at: '2026-05-14T09:50', by: 'Carmen Aguilar Ponce', idDoc: 'INE' }, consult: closed('2026-05-14T10:03', '2026-05-14T11:47', 'RCT-2026-000912'), log: [L('2026-05-14T11:47', 6)] }),
    A('CIT-2026-000402', '1203', '2026-01-21T12:00', 6, '2026-01-14T09:00', '2026-01-14T09:20', {
      checkIn: { at: '2026-01-21T11:52', by: 'Carmen Aguilar Ponce', idDoc: 'INE' }, consult: closed('2026-01-21T12:04', '2026-01-21T13:40', 'RCT-2026-000188'), log: [L('2026-01-21T13:40', 6)] }),
    // Coming days
    A('CIT-2026-004796', '1702', '2026-11-20T08:00', 2, '2026-11-09T13:40', '2026-11-09T13:55'),
    A('CIT-2026-004866', '2155', '2026-11-20T10:00', 2, '2026-11-13T12:10', null, { free: true, replaces: 'CIT-2026-004663', log: [L('2026-11-13T12:10', 2)] }),
    A('CIT-2026-004827', '2333', '2026-11-23T10:00', 2, '2026-11-12T19:00', '2026-11-12T19:20'),
    A('CIT-2026-004881', '2350', '2026-11-25T08:00', 2, '2026-11-14T08:30', '2026-11-14T08:45'),
    A('CIT-2026-004893', '2372', '2026-11-27T12:00', 2, '2026-11-15T17:00', '2026-11-15T17:30'),
  ];
  const R = (folio: string, cita: string, patientId: string, issuedAt: string, weight: string, height: string, dx: string, tx: string, meds: string[], svcs: string[], obs: string, result: string): Prescription =>
    ({ folio, cita, patientId, issuedAt, weight, height, dx, tx, meds, svcs, obs, result });
  const prescriptions = [
    R('RCT-2026-002296', 'CIT-2026-004731', '1844', '2026-11-17T09:56', '82.0', '1.72', 'Hipertensión arterial sistémica en control.', 'Continuar la alimentación baja en sal y la actividad física diaria.',
      ['Enalapril 10 mg, tabletas: tomar 1 tableta cada 12 horas durante 30 días.'], ['Monitoreo Holter: registro del ritmo cardiaco durante 24 horas.'], 'Volver a consulta en 3 meses.', 'Seguimiento en 3 meses.'),
    R('RCT-2026-002281', 'CIT-2026-004709', '2077', '2026-11-16T09:47', '90.5', '1.78', 'Dolor torácico de origen no cardiaco.', 'Reposo relativo por 3 días y evitar esfuerzos intensos.',
      ['Paracetamol 500 mg, tabletas: tomar 1 tableta cada 8 horas si hay dolor, máximo 3 días.'], [], 'Si el dolor vuelve con falta de aire, acudir a urgencias.', 'Alta.'),
    R('RCT-2026-002264', 'CIT-2026-004655', '1990', '2026-11-12T11:40', '70.2', '1.58', 'Arritmia sinusal benigna.', 'Disminuir el café y dormir al menos 7 horas.',
      [], ['Electrocardiograma: control en 2 meses.'], 'Sin medicamentos por ahora.', 'Seguimiento en 2 meses.'),
    R('RCT-2026-002230', 'CIT-2026-004588', '1702', '2026-11-09T13:35', '68.0', '1.55', 'Insuficiencia cardiaca leve, estable.', 'Restringir líquidos a 1.5 litros al día y pesarse diario.',
      ['Furosemida 20 mg, tabletas: tomar 1 tableta cada 24 horas por la mañana durante 30 días.'], ['Análisis de sangre: electrolitos y función renal en 2 semanas.'], 'Volver a consulta el viernes 20 de noviembre.', 'Seguimiento.'),
    R('RCT-2026-000912', 'CIT-2026-002145', '1203', '2026-05-14T11:47', '79.5', '1.70', 'Arritmia en estudio.', 'Evitar café y alcohol; registrar las palpitaciones.',
      [], ['Monitoreo Holter.'], 'Volver con el resultado del Holter.', 'Seguimiento.'),
    R('RCT-2026-000188', 'CIT-2026-000402', '1203', '2026-01-21T13:40', '78.0', '1.70', 'Palpitaciones ocasionales.', 'Dieta baja en sal y caminata diaria.',
      [], ['Electrocardiograma.'], 'Control en 4 meses.', 'Seguimiento en 4 meses.'),
  ];
  const history: Data['history'] = {
    '1203': [
      { date: '2026-05-14T10:00', specialty: 'Cardiología', doctor: doctor.name, cita: 'CIT-2026-002145', rx: 'RCT-2026-000912' },
      { date: '2026-03-09T08:00', specialty: 'Medicina general', doctor: 'Dr. Ricardo Peña Ortiz', cita: 'CIT-2026-001388', rx: null },
      { date: '2026-01-21T12:00', specialty: 'Cardiología', doctor: doctor.name, cita: 'CIT-2026-000402', rx: 'RCT-2026-000188' },
      { date: '2025-11-20T10:00', specialty: 'Medicina general', doctor: 'Dr. Ricardo Peña Ortiz', cita: 'CIT-2025-009114', rx: null },
    ],
  };
  const results: Data['results'] = {
    '1203': [
      { folio: 'SRV-2026-000214', name: 'Monitoreo Holter', at: '2026-05-19T09:00', minutes: 60, lab: 'Laboratorio de Cardiología', tech: 'Fernando Ruiz Peña', values: ['Frecuencia cardiaca promedio: 72 lpm (mínima 54, máxima 128).', 'Extrasístoles ventriculares aisladas: 312 en 24 horas.', 'Pausas mayores de 2 segundos: ninguna.'] },
      { folio: 'SRV-2026-000098', name: 'Análisis de sangre', at: '2026-03-10T07:30', minutes: 60, lab: 'Laboratorio de Servicios generales', tech: 'Karla Ibáñez Torres', values: ['Hemoglobina: 14.1 g/dL.', 'Glucosa: 98 mg/dL.', 'Colesterol total: 205 mg/dL.', 'Potasio: 4.2 mmol/L.'] },
      { folio: 'SRV-2026-000031', name: 'Electrocardiograma', at: '2026-01-23T11:00', minutes: 60, lab: 'Laboratorio de Cardiología', tech: 'Fernando Ruiz Peña', values: ['Ritmo sinusal, 78 lpm.', 'PR 160 ms, QRS 90 ms, QTc 420 ms.', 'Sin alteraciones del segmento ST.'] },
      { folio: 'SRV-2025-001877', name: 'Análisis de orina', at: '2025-11-24T08:00', minutes: 60, lab: 'Laboratorio de Servicios generales', tech: 'Luis Ortega Paz', values: ['Densidad: 1.020.', 'pH: 6.0.', 'Proteínas y glucosa: negativas.'] },
    ],
  };
  const clinical: Data['clinical'] = {
    '1203': { allergy: [{ text: 'Sin alergias registradas', when: '2026-05-14T11:47' }], body: [{ text: '1.70 m y 79.5 kg', when: '2026-05-14T11:47' }] },
  };
  const foreign: ForeignAppointment[] = [
    { folio: 'CIT-2026-001388', patientId: '1203', start: '2026-03-09T08:00', doctor: 'Dr. Ricardo Peña Ortiz', specialty: 'Medicina general', price: 500, log: [L('2026-03-02T10:00', 1), L('2026-03-02T10:30', 2), L('2026-03-09T09:52', 6)] },
  ];
  return { v: VERSION, doctor, patients, appointments, prescriptions, clinical, history, results, foreign, nextRx: 2317, nextLog: logSeq + 1, password: 'demo-hospital-2026' };
}

function load(): Data {
  try {
    const d = JSON.parse(sessionStorage.getItem(KEY) ?? 'null') as Data | null;
    if (d && d.v === VERSION) return d;
  } catch { /* corrupted demo data: start again */ }
  const d = seed();
  sessionStorage.setItem(KEY, JSON.stringify(d));
  return d;
}
const PAGE_LOADED = Date.now();
let data = load();
const save = () => sessionStorage.setItem(KEY, JSON.stringify(data));
const nowIso = (): string => {
  // The demo clock advances with real time from the moment the page loaded, so autosave stamps move forward.
  const t = new Date(NOW.getTime() + (Date.now() - PAGE_LOADED));
  return `${t.getFullYear()}-${String(t.getMonth() + 1).padStart(2, '0')}-${String(t.getDate()).padStart(2, '0')}T${String(t.getHours()).padStart(2, '0')}:${String(t.getMinutes()).padStart(2, '0')}`;
};

export function resetDemo(): void {
  sessionStorage.removeItem(KEY);
  data = load();
}

// ---- Reads --------------------------------------------------------------------------------------------------------------------
export const doctor = (): Doctor => data.doctor;
export const patient = (id: string): Patient => data.patients.find((p) => p.id === id)!;
export const appointments = (): Appointment[] => data.appointments;
export const appointment = (folio: string): Appointment | undefined => data.appointments.find((a) => a.folio === folio);
export const prescriptions = (): Prescription[] => [...data.prescriptions].sort((a, b) => b.issuedAt.localeCompare(a.issuedAt));
/** D-142: only prescriptions this doctor issued are ever returned. */
export const prescription = (folio: string): Prescription | undefined => data.prescriptions.find((r) => r.folio === folio);
export const history = (patientId: string): HistoryItem[] => data.history[patientId] ?? [];
export const results = (patientId: string): ServiceResult[] => data.results[patientId] ?? [];
export const clinical = (patientId: string) => data.clinical[patientId] ?? { allergy: [], body: [] };

export const at = (iso: string): Date => new Date(iso);
export const addMin = (iso: string, m: number): Date => new Date(at(iso).getTime() + m * 60_000);
export const nowDate = (): Date => new Date(NOW.getTime() + (Date.now() - PAGE_LOADED));

/** Deadline of the 24-hour clinical window of a started consultation (D-57). */
export const deadline = (a: Appointment): Date => addMin(a.start, 24 * 60);
/** In progress after its two hours: «Por cerrar». */
export const toClose = (a: Appointment): boolean => a.consult?.state === 'progress' && nowDate() >= addMin(a.start, 120);
/** D-24: the record is open from 24 hours before a paid appointment until its consultation closes. */
export function recordOpen(a: Appointment): boolean {
  if (a.consult?.state === 'progress') return true;
  if (a.status !== 2 || a.consult) return false;
  return nowDate() >= addMin(a.start, -24 * 60);
}

/** The patient's appointment log for the rubric view (D-114): this doctor's appointments and others', newest first. */
export function patientLog(patientId: string) {
  const mine = data.appointments.filter((a) => a.patientId === patientId).flatMap((a) => a.log.map((l) => {
    const rx = a.consult?.state === 'closed' ? prescription(a.consult.rx) : undefined;
    return { ...l, folio: a.folio, start: a.start, doctor: data.doctor.name, specialty: data.doctor.specialty, price: a.free ? 0 : PRICE, dx: l.status === 6 && rx ? rx.dx : null };
  }));
  const others = data.foreign.filter((f) => f.patientId === patientId).flatMap((f) => f.log.map((l) => ({ ...l, folio: f.folio, start: f.start, doctor: f.doctor, specialty: f.specialty, price: f.price, dx: null })));
  return [...mine, ...others].sort((x, y) => y.at.localeCompare(x.at) || y.id.localeCompare(x.id));
}
/** Patients this doctor has had an appointment with, found by identifier or name. */
export async function findPatient(q: string): Promise<Patient | null> {
  await delay(250);
  const k = q.trim().toLowerCase();
  if (!k) return null;
  const mine = new Set(data.appointments.map((a) => a.patientId));
  return data.patients.find((p) => mine.has(p.id) && (p.id === k || p.name.toLowerCase().includes(k))) ?? null;
}

// ---- Consultation (D-30): start, autosave with revision check, close, declare incomplete ----------------------------------------
export type SaveResult = { ok: true; rev: number; savedAt: string } | { ok: false; error: 'conflicto' | 'falla' | 'fuera_de_red' | 'estado'; rev?: number; savedAt?: string };
const sim = { failNext: false, otherTab: false };
/** Demonstration switches: the next save fails, or another tab saved first. */
export const simulate = (what: 'falla' | 'otra_pestana'): void => { if (what === 'falla') sim.failNext = true; else sim.otherTab = true; };

export async function startConsultation(folio: string): Promise<{ ok: boolean }> {
  await delay();
  const a = appointment(folio);
  if (!a || a.status !== 2 || !a.checkIn || a.consult) return { ok: false };
  a.consult = { state: 'progress', startedAt: nowIso(), rev: 1, savedAt: nowIso(), draft: empty() };
  save();
  return { ok: true };
}

export async function saveDraft(folio: string, draft: Draft, rev: number): Promise<SaveResult> {
  await delay(600);
  if (sessionStorage.getItem('medico.fueraRed')) return { ok: false, error: 'fuera_de_red' };
  const a = appointment(folio);
  if (!a || a.consult?.state !== 'progress') return { ok: false, error: 'estado' };
  if (sim.failNext) { sim.failNext = false; return { ok: false, error: 'falla' }; }
  if (sim.otherTab) { sim.otherTab = false; a.consult.rev += 1; a.consult.savedAt = nowIso(); save(); }
  if (rev !== a.consult.rev) return { ok: false, error: 'conflicto', rev: a.consult.rev, savedAt: a.consult.savedAt };
  a.consult.draft = draft;
  a.consult.rev += 1;
  a.consult.savedAt = nowIso();
  save();
  return { ok: true, rev: a.consult.rev, savedAt: a.consult.savedAt };
}

/** Explicit, atomic closure: only the last saved revision closes, with diagnosis, treatment and result (D-30; RN-45). */
export async function closeConsultation(folio: string, rev: number): Promise<{ ok: true; rx: string } | { ok: false; error: 'conflicto' | 'faltan' | 'estado' }> {
  await delay(700);
  const a = appointment(folio);
  if (!a || a.consult?.state !== 'progress') return { ok: false, error: 'estado' };
  if (rev !== a.consult.rev) return { ok: false, error: 'conflicto' };
  const d = a.consult.draft;
  if (!d.dx.trim() || !d.tx.trim() || !d.result.trim()) return { ok: false, error: 'faltan' };
  const folioRx = `RCT-2026-${String(data.nextRx++).padStart(6, '0')}`;
  const t = nowIso();
  data.prescriptions.push({
    folio: folioRx, cita: a.folio, patientId: a.patientId, issuedAt: t, weight: d.weight, height: d.height, dx: d.dx.trim(), tx: d.tx.trim(),
    meds: d.meds.filter((m) => m.med.trim()).map((m) => `${m.med.trim()}${m.ind.trim() ? ': ' + m.ind.trim() : ''}`),
    svcs: d.svcs.filter((s) => s.svc.trim()).map((s) => `${s.svc.trim()}${s.ind.trim() ? ': ' + s.ind.trim() : ''}`),
    obs: d.obs.trim(), result: d.result.trim(),
  });
  const c = (data.clinical[a.patientId] ??= { allergy: [], body: [] });
  if (d.allergy.trim()) c.allergy.unshift({ text: d.allergy.trim(), when: t });
  if (d.weight && d.height) c.body.unshift({ text: `${d.height} m y ${d.weight} kg`, when: t });
  a.consult = { state: 'closed', startedAt: a.consult.startedAt, closedAt: t, rx: folioRx };
  a.status = 6;
  a.log.push({ id: `BEC-${String(data.nextLog++).padStart(7, '0')}`, at: t, status: 6 });
  save();
  return { ok: true, rx: folioRx };
}

export async function declareIncomplete(folio: string, reason: string, care: 'none' | 'partial'): Promise<{ ok: boolean }> {
  await delay(600);
  const a = appointment(folio);
  if (!a || a.consult?.state !== 'progress' || !reason.trim()) return { ok: false };
  const t = nowIso();
  a.consult = { state: 'incomplete', startedAt: a.consult.startedAt, at: t, by: 'doctor', reason: reason.trim(), care };
  a.status = 8;
  a.log.push({ id: `BEC-${String(data.nextLog++).padStart(7, '0')}`, at: t, status: 8 });
  save();
  return { ok: true };
}

// ---- Cancellation requests (D-122): mandatory reason, before the start, never withdrawn ------------------------------------------
export async function requestCancellation(folio: string, reason: string): Promise<{ ok: true } | { ok: false; error: 'motivo' | 'ya_empezo' | 'ya_enviada' }> {
  await delay(500);
  const a = appointment(folio)!;
  if (!reason.trim()) return { ok: false, error: 'motivo' };
  if (a.request) return { ok: false, error: 'ya_enviada' };
  if (a.consult || nowDate() >= at(a.start)) return { ok: false, error: 'ya_empezo' };
  a.request = { sentAt: nowIso(), reason: reason.trim(), decision: 'pendiente' };
  save();
  return { ok: true };
}

// ---- Profile (D-121): only contact e-mail, telephone and password ----------------------------------------------------------------
export async function updateContact(field: 'email' | 'phone', value: string): Promise<{ ok: boolean }> {
  await delay();
  data.doctor[field] = value;
  save();
  return { ok: true };
}
export async function changePassword(current: string, next: string): Promise<{ ok: true } | { ok: false; error: 'actual' }> {
  await delay(500);
  if (current !== data.password) return { ok: false, error: 'actual' };
  data.password = next;
  save();
  return { ok: true };
}
