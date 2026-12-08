// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory consultations for USE_MOCKS=true (M5): the same rules as 018_consultas.sql (assigned doctor only, check-in, state 2, clinical window, stale
// revision, required fields, atomic closure, the doctor's prescription). Fictional data; the real behavior is proved in
// espanol/DB/pruebas/prueba_consultas.sql, not here. xd
import type {
  CloseConsultationResponse, DoctorPrescriptionListItem, LogPage, ConsultationDetail, DeclareIncompleteResponse, MedicationLine, PrescriptionView,
  ReceptionInProgressItem, SaveConsultationRequest, SaveConsultationResponse, ServiceLine,
} from '../shared/contract.js';
import { AppError } from './errors.js';
import { toOffsetIso } from './time.js';

const HOUR = 3_600_000;
const DOCTOR = 'DOC-MGE-00001';
const DOCTOR_NAME = 'Dr. Demo Uno';

interface MockCase {
  folio: string;
  doctor: string;
  patientId: number;
  patient: string;
  age: number;
  startMs: number;
  arrived: boolean;
  status: number; // 2 consultation, 6 completed, 8 incomplete care xd
  state: 'none' | 'in_progress' | 'issued' | 'incomplete';
  revision: number;
  startedMs: number | null;
  savedMs: number | null;
  issuedMs: number | null;
  prescriptionFolio: string | null;
  data: Omit<SaveConsultationRequest, 'revision'>;
}

let cases = new Map<string, MockCase>();
let issuedCount = 0;
let clockOffsetMs = 0;
// Tests move the clock instead of waiting: a positive offset makes the mock think it is later xd
const now = () => Date.now() + clockOffsetMs;

const emptyData = (): Omit<SaveConsultationRequest, 'revision'> => ({
  weightKg: null, heightM: null, findings: null, diagnosis: null, treatment: null, treatmentDuration: null, observations: null, outcome: null, medications: [], services: [],
});

function seed(): void {
  const base = Math.floor((Date.now() - HOUR) / 1_800_000) * 1_800_000; // started an hour ago, on the 30-minute grid xd
  const mk = (folio: string, doctor: string, patientId: number, patient: string, age: number, startMs: number, arrived: boolean): MockCase => ({
    folio, doctor, patientId, patient, age, startMs, arrived, status: 2, state: 'none', revision: 0, startedMs: null, savedMs: null, issuedMs: null, prescriptionFolio: null, data: emptyData(),
  });
  cases = new Map([
    ['CIT-2026-000201', mk('CIT-2026-000201', DOCTOR, 1, 'Paciente Demo Adulto', 35, base, true)],
    ['CIT-2026-000202', mk('CIT-2026-000202', DOCTOR, 3, 'Paciente Demo Inactivo', 41, base - 1_800_000, false)],
    ['CIT-2026-000203', mk('CIT-2026-000203', 'DOC-PED-00001', 2, 'Paciente Demo Menor', 8, base - 3_600_000, true)],
    ['CIT-2026-000204', mk('CIT-2026-000204', DOCTOR, 2, 'Paciente Demo Menor', 8, base + 6 * HOUR, true)], // not yet its start time xd
  ]);
  issuedCount = 0;
  clockOffsetMs = 0;
}
seed();

export function resetMockConsultations(): void {
  seed();
}
export function advanceMockClock(ms: number): void {
  clockOffsetMs += ms;
}

const revisionText = (n: number) => '0x' + n.toString(16).padStart(16, '0');

function own(folio: string, doctor: string): MockCase {
  const c = cases.get(folio);
  if (!c || c.doctor !== doctor) throw new AppError('APPOINTMENT_NOT_FOUND', 'La cita no existe para este doctor.');
  return c;
}

// Applies the 24-hour clinical window like usp_aplicar_ventana_clinica: marks the consultation and then rejects xd
function applyWindow(c: MockCase): void {
  if (c.status !== 2 || now() < c.startMs + 24 * HOUR) return;
  if (c.state === 'in_progress' || (c.state === 'none' && c.arrived)) {
    c.state = c.state === 'none' ? 'none' : 'incomplete';
    c.status = 8;
    throw new AppError('CONSULTATION_WINDOW_CLOSED');
  }
}

function detail(c: MockCase, already: boolean | null): ConsultationDetail {
  return {
    folio: c.folio, patient: c.patient, birthDate: '1990-05-15', ageYears: c.age, gender: null, specialty: 'Medicina general', room: 'Consultorio 1',
    startAt: toOffsetIso(new Date(c.startMs)), endAt: toOffsetIso(new Date(c.startMs + 2 * HOUR)), arrivedAt: c.arrived ? toOffsetIso(new Date(c.startMs - 5 * 60_000)) : null,
    state: c.state === 'none' ? 'in_progress' : c.state, revision: revisionText(c.revision), startedAt: toOffsetIso(new Date(c.startedMs ?? now())),
    lastSavedAt: toOffsetIso(new Date(c.savedMs ?? c.startedMs ?? now())), windowEndsAt: toOffsetIso(new Date(c.startMs + 24 * HOUR)),
    toClose: c.state === 'in_progress' && now() >= c.startMs + 2 * HOUR,
    weightKg: c.data.weightKg, heightM: c.data.heightM, findings: c.data.findings, diagnosis: c.data.diagnosis, treatment: c.data.treatment,
    treatmentDuration: c.data.treatmentDuration, observations: c.data.observations, outcome: c.data.outcome,
    prescriptionFolio: c.prescriptionFolio, issuedAt: c.issuedMs === null ? null : toOffsetIso(new Date(c.issuedMs)), alreadyStarted: already,
    medications: c.data.medications, services: c.data.services,
  };
}

export function startConsultation(folio: string, doctor: string): ConsultationDetail {
  const c = own(folio, doctor);
  applyWindow(c);
  if (c.state === 'in_progress') return detail(c, true);
  if (c.state !== 'none') throw new AppError('CONSULTATION_NOT_IN_PROGRESS');
  if (c.status !== 2) throw new AppError('CONSULTATION_WRONG_STATUS');
  if (!c.arrived) throw new AppError('CONSULTATION_NOT_CHECKED_IN');
  if (now() < c.startMs) throw new AppError('CONSULTATION_BEFORE_START');
  c.state = 'in_progress';
  c.startedMs = now();
  c.savedMs = now();
  c.revision = 1;
  return detail(c, false);
}

export function getConsultation(folio: string, doctor: string): ConsultationDetail {
  const c = own(folio, doctor);
  applyWindow(c);
  if (c.state === 'none') throw new AppError('CONSULTATION_NOT_IN_PROGRESS', 'No hay una consulta iniciada para esta cita.');
  return detail(c, null);
}

export function saveConsultation(folio: string, doctor: string, body: SaveConsultationRequest): SaveConsultationResponse {
  const c = own(folio, doctor);
  applyWindow(c);
  if (c.state !== 'in_progress') throw new AppError('CONSULTATION_NOT_IN_PROGRESS');
  if (body.revision !== revisionText(c.revision)) throw new AppError('CONSULTATION_STALE_REVISION');
  const { revision: _revision, ...data } = body;
  c.data = data;
  c.revision += 1;
  c.savedMs = now();
  return { revision: revisionText(c.revision), savedAt: toOffsetIso(new Date(c.savedMs)) };
}

const blank = (s: string | null) => s === null || s.trim() === '';

export function closeConsultation(folio: string, doctor: string, revision: string): CloseConsultationResponse {
  const c = own(folio, doctor);
  applyWindow(c);
  if (c.state !== 'in_progress') throw new AppError('CONSULTATION_NOT_IN_PROGRESS');
  if (revision !== revisionText(c.revision)) throw new AppError('CONSULTATION_STALE_REVISION');
  if (now() < c.startMs) throw new AppError('CONSULTATION_BEFORE_START');
  if (blank(c.data.diagnosis) || blank(c.data.treatment) || blank(c.data.treatmentDuration) || blank(c.data.outcome)) throw new AppError('CONSULTATION_REQUIRED_FIELDS');
  issuedCount += 1;
  c.state = 'issued';
  c.status = 6;
  c.issuedMs = now();
  c.prescriptionFolio = `RCT-${new Date(now() - 6 * HOUR).getUTCFullYear()}-${String(issuedCount).padStart(6, '0')}`;
  return { prescriptionFolio: c.prescriptionFolio, issuedAt: toOffsetIso(new Date(c.issuedMs)), appointmentFolio: folio, appointmentStatus: 'Completada' };
}

function declare(c: MockCase, careProvided: 'none' | 'partial'): DeclareIncompleteResponse {
  if (c.state !== 'none' && c.state !== 'in_progress') throw new AppError('CONSULTATION_NOT_IN_PROGRESS');
  if (c.status !== 2) throw new AppError('CONSULTATION_WRONG_STATUS');
  if (c.state === 'none') throw new AppError('INCOMPLETE_DECLARATION_NOT_ALLOWED');
  c.state = 'incomplete';
  c.status = 8;
  return { caseId: 1, appointmentFolio: c.folio, appointmentStatus: 'Atención incompleta' };
}

export function declareIncomplete(folio: string, doctor: string, careProvided: 'none' | 'partial'): DeclareIncompleteResponse {
  const c = own(folio, doctor);
  applyWindow(c);
  return declare(c, careProvided);
}

export function declareIncompleteByReception(folio: string, careProvided: 'none' | 'partial'): DeclareIncompleteResponse {
  const c = cases.get(folio);
  if (!c) throw new AppError('VALIDATION_ERROR');
  applyWindow(c);
  return declare(c, careProvided);
}

export function receptionInProgress(): ReceptionInProgressItem[] {
  return [...cases.values()]
    .filter((c) => c.state === 'in_progress')
    .map((c) => ({
      folio: c.folio, patient: c.patient, doctor: c.doctor === DOCTOR ? DOCTOR_NAME : 'Dr. Demo Dos', room: 'Consultorio 1', startAt: toOffsetIso(new Date(c.startMs)),
      startedAt: toOffsetIso(new Date(c.startedMs ?? now())), windowEndsAt: toOffsetIso(new Date(c.startMs + 24 * HOUR)), canDeclare: true,
    }));
}

function view(c: MockCase): PrescriptionView {
  return {
    prescriptionFolio: c.prescriptionFolio!, issuedAt: toOffsetIso(new Date(c.issuedMs!)), appointmentFolio: c.folio, specialty: 'Medicina general',
    doctor: c.doctor === DOCTOR ? DOCTOR_NAME : 'Dr. Demo Dos', doctorLicense: 'CED-0000001', patient: c.patient, patientAgeYears: c.age, weightKg: c.data.weightKg, heightM: c.data.heightM,
    findings: c.data.findings, diagnosis: c.data.diagnosis ?? '', treatment: c.data.treatment ?? '', treatmentDuration: c.data.treatmentDuration ?? '', observations: c.data.observations,
    medications: c.data.medications as MedicationLine[], services: c.data.services as ServiceLine[],
  };
}

export function doctorPrescription(folio: string, doctor: string): PrescriptionView {
  const c = [...cases.values()].find((x) => (x.prescriptionFolio === folio || x.folio === folio) && x.state === 'issued' && x.doctor === doctor);
  if (!c) throw new AppError('CONSULTATION_PRESCRIPTION_NOT_FOUND');
  return view(c);
}

// Rubric 3P (038, usp_listar_recetas_doctor): the whole history of the doctor's issued prescriptions, newest first, with no 30-day limit. The fixed rows are older
// than 30 days on purpose; the prescriptions issued in this mock session are added. Another doctor's, an incomplete one and one in progress never appear xd
const DAY = 24 * HOUR;
const fixedHistory = (): Array<DoctorPrescriptionListItem & { doctorIdentifier: string }> => [
  { prescriptionFolio: 'RCT-2026-000901', issuedAt: toOffsetIso(new Date(Date.now() - 40 * DAY)), appointmentFolio: 'CIT-2026-000901', patientId: 1, patient: 'Paciente Demo Adulto', patientAgeYears: 35, doctor: DOCTOR_NAME, doctorLicense: 'CED-0000001', diagnosis: 'Faringitis aguda', treatment: 'Antiinflamatorio y reposo', treatmentDuration: '7 días', observations: null, medications: [{ lineNumber: 1, text: 'Ibuprofeno 400 mg', instructions: 'Una tableta cada 8 horas con alimento' }], doctorIdentifier: DOCTOR },
  { prescriptionFolio: 'RCT-2026-000902', issuedAt: toOffsetIso(new Date(Date.now() - 25 * DAY)), appointmentFolio: 'CIT-2026-000902', patientId: 2, patient: 'Paciente Demo Menor', patientAgeYears: 8, doctor: DOCTOR_NAME, doctorLicense: 'CED-0000001', diagnosis: 'Control de niño sano', treatment: 'Sin tratamiento farmacológico', treatmentDuration: '4 semanas', observations: 'Volver a control', medications: [], doctorIdentifier: DOCTOR },
];
const plain = (s: string) => s.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();

export function doctorPrescriptionList(doctor: string, f: { from: string | null; to: string | null; q: string | null }, page: number, pageSize: number): LogPage<DoctorPrescriptionListItem> {
  const inRange = (d: string | null) => d === null || (d >= '2000-01-01' && d <= '2999-12-31');
  if (!inRange(f.from) || !inRange(f.to) || (f.from !== null && f.to !== null && f.to < f.from)) throw new AppError('PERIOD_INVALID');
  if (page < 1 || page > 1_000_000 || pageSize < 1 || pageSize > 100) throw new AppError('READ_FILTER_INVALID');
  const issued: Array<DoctorPrescriptionListItem & { doctorIdentifier: string }> = [...cases.values()]
    .filter((c) => c.state === 'issued')
    .map((c) => {
      const v = view(c);
      return {
        prescriptionFolio: v.prescriptionFolio, issuedAt: v.issuedAt, appointmentFolio: v.appointmentFolio, patientId: c.patientId, patient: v.patient, patientAgeYears: v.patientAgeYears,
        doctor: v.doctor, doctorLicense: v.doctorLicense, diagnosis: v.diagnosis, treatment: v.treatment, treatmentDuration: v.treatmentDuration, observations: v.observations,
        medications: v.medications.map((m, i) => ({ lineNumber: i + 1, text: m.text, instructions: m.instructions })), doctorIdentifier: c.doctor,
      };
    });
  const q = f.q === null ? null : plain(f.q);
  const hit = [...fixedHistory(), ...issued]
    .filter((r) => r.doctorIdentifier === doctor)
    .filter((r) => (f.from === null || r.issuedAt.slice(0, 10) >= f.from) && (f.to === null || r.issuedAt.slice(0, 10) <= f.to))
    .filter((r) => q === null || plain(r.prescriptionFolio).includes(q) || plain(r.appointmentFolio).includes(q) || plain(r.patient).includes(q))
    .sort((a, b) => Date.parse(b.issuedAt) - Date.parse(a.issuedAt))
    .map(({ doctorIdentifier: _d, ...row }) => row);
  return { total: hit.length, page, pageSize, items: hit.slice((page - 1) * pageSize, page * pageSize) };
}
