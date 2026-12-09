// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory consultations for USE_MOCKS=true (M5): the same rules as 018_consultas.sql (assigned doctor only, check-in, state 2, clinical window, stale
// revision, required fields, atomic closure, the doctor's prescription). Fictional data; the real behavior is proved in
// espanol/DB/pruebas/prueba_consultas.sql, not here. xd
import type {
  CloseConsultationResponse, DoctorPatientFile, DoctorPrescriptionListItem, DoctorProfile, IncompleteCaseDetail, LogPage,
  ConsultationDetail, DeclareIncompleteResponse, MedicationLine, PatientServiceResult, PrescriptionView, ReceptionInProgressItem, SaveConsultationRequest,
  SaveConsultationResponse, ServiceLine,
} from '../shared/contract.js';
import { AppError } from './errors.js';
import * as health from './healthMock.js';
import { listDemoPatients } from './mocks.js';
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
  data: Omit<SaveConsultationRequest, 'revision' | 'allergies'>;
  /** The allergies this consultation adds (041, item 6); copied to the health mock at closure */
  allergies: string[];
  /** Who opened the incomplete case and why (status 8); the 24-hour window is the system (D-57, D-81) */
  incomplete: { by: 'system' | 'receptionist' | 'doctor'; byName: string | null; atMs: number; reason: string; careProvided: 'none' | 'partial' | null } | null;
}

let cases = new Map<string, MockCase>();
let issuedCount = 0;
let clockOffsetMs = 0;
// Tests move the clock instead of waiting: a positive offset makes the mock think it is later xd
const now = () => Date.now() + clockOffsetMs;

// The fixed text of an incomplete case the system opened at the end of the 24-hour window (D-79; the same text as the database) xd
const SYSTEM_REASON = 'No se cerró dentro de la ventana clínica de 24 horas';

const emptyData = (): Omit<SaveConsultationRequest, 'revision' | 'allergies'> => ({
  weightKg: null, heightM: null, findings: null, diagnosis: null, treatment: null, treatmentDuration: null, observations: null, outcome: null, medications: [], services: [],
});

function seed(): void {
  const base = Math.floor((Date.now() - HOUR) / 1_800_000) * 1_800_000; // started an hour ago, on the 30-minute grid xd
  const mk = (folio: string, doctor: string, patientId: number, patient: string, age: number, startMs: number, arrived: boolean): MockCase => ({
    folio, doctor, patientId, patient, age, startMs, arrived, status: 2, state: 'none', revision: 0, startedMs: null, savedMs: null, issuedMs: null, prescriptionFolio: null, data: emptyData(),
    allergies: [], incomplete: null,
  });
  // An incomplete case opened by the system three days ago, with no prescription (the seed 007 shape, D-140): the doctor's incomplete-case read must work without one xd
  const old = mk('CIT-2026-000205', DOCTOR, 1, 'Paciente Demo Adulto', 35, base - 72 * HOUR, true);
  old.status = 8;
  old.state = 'incomplete';
  old.incomplete = { by: 'system', byName: null, atMs: base - 48 * HOUR, reason: SYSTEM_REASON, careProvided: null };
  cases = new Map([
    ['CIT-2026-000201', mk('CIT-2026-000201', DOCTOR, 1, 'Paciente Demo Adulto', 35, base, true)],
    ['CIT-2026-000202', mk('CIT-2026-000202', DOCTOR, 3, 'Paciente Demo Inactivo', 41, base - 1_800_000, false)],
    ['CIT-2026-000203', mk('CIT-2026-000203', 'DOC-PED-00001', 2, 'Paciente Demo Menor', 8, base - 3_600_000, true)],
    ['CIT-2026-000204', mk('CIT-2026-000204', DOCTOR, 2, 'Paciente Demo Menor', 8, base + 6 * HOUR, true)], // not yet its start time xd
    ['CIT-2026-000205', old],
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
    c.incomplete = { by: 'system', byName: null, atMs: c.startMs + 24 * HOUR, reason: SYSTEM_REASON, careProvided: null };
    throw new AppError('CONSULTATION_WINDOW_CLOSED');
  }
}

function detail(c: MockCase, already: boolean | null): ConsultationDetail {
  return {
    folio: c.folio, patientId: c.patientId, patient: c.patient, birthDate: '1990-05-15', ageYears: c.age, gender: null, specialty: 'Medicina general', room: 'Consultorio 1',
    startAt: toOffsetIso(new Date(c.startMs)), endAt: toOffsetIso(new Date(c.startMs + 2 * HOUR)), arrivedAt: c.arrived ? toOffsetIso(new Date(c.startMs - 5 * 60_000)) : null,
    state: c.state === 'none' ? 'in_progress' : c.state, revision: revisionText(c.revision), startedAt: toOffsetIso(new Date(c.startedMs ?? now())),
    lastSavedAt: toOffsetIso(new Date(c.savedMs ?? c.startedMs ?? now())), windowEndsAt: toOffsetIso(new Date(c.startMs + 24 * HOUR)),
    toClose: c.state === 'in_progress' && now() >= c.startMs + 2 * HOUR,
    weightKg: c.data.weightKg, heightM: c.data.heightM, findings: c.data.findings, diagnosis: c.data.diagnosis, treatment: c.data.treatment,
    treatmentDuration: c.data.treatmentDuration, observations: c.data.observations, outcome: c.data.outcome,
    prescriptionFolio: c.prescriptionFolio, issuedAt: c.issuedMs === null ? null : toOffsetIso(new Date(c.issuedMs)), alreadyStarted: already,
    medications: c.data.medications, services: c.data.services, allergies: c.allergies.map((description, i) => ({ lineNumber: i + 1, description })),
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
  const { revision: _revision, allergies, ...data } = body;
  // 041: the same checks as the procedure: an absent list keeps what is saved, [] clears it, a duplicate is 51303 (the route already validated the shape) xd
  if (allergies !== undefined) {
    const keys = new Set(allergies.map((a) => a.trim().toLowerCase()));
    if (keys.size !== allergies.length) throw new AppError('ALLERGY_LINE_DUPLICATED');
    c.allergies = allergies.map((a) => a.trim());
  }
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
  // D-120: each allergy of the consultation enters the patient's record as a new clinician entry; the earlier ones stay xd
  if (c.allergies.length > 0) health.addClinicianAllergies(c.patientId, c.allergies, DOCTOR_NAME, c.issuedMs);
  return { prescriptionFolio: c.prescriptionFolio, issuedAt: toOffsetIso(new Date(c.issuedMs)), appointmentFolio: folio, appointmentStatus: 'Completada' };
}

function declare(c: MockCase, careProvided: 'none' | 'partial', by: 'receptionist' | 'doctor', reason: string, byName: string): DeclareIncompleteResponse {
  if (c.state !== 'none' && c.state !== 'in_progress') throw new AppError('CONSULTATION_NOT_IN_PROGRESS');
  if (c.status !== 2) throw new AppError('CONSULTATION_WRONG_STATUS');
  if (c.state === 'none') {
    // D-140 (supersedes D-92 in part): reception declares a paid consultation with an arrival that the doctor never started. The doctor never does (51146, unchanged). PROVISIONAL readings (block 5, open
    // question 7.2): only from the start time, and only as 'none' (nothing was started, so no partial care) xd
    if (by === 'doctor' || !c.arrived || now() < c.startMs) throw new AppError('INCOMPLETE_DECLARATION_NOT_ALLOWED');
    if (careProvided !== 'none') throw new AppError('VALIDATION_ERROR');
  }
  c.state = 'incomplete';
  c.status = 8;
  c.incomplete = { by, byName, atMs: now(), reason, careProvided };
  return { caseId: 1, appointmentFolio: c.folio, appointmentStatus: 'Atención incompleta' };
}

export function declareIncomplete(folio: string, doctor: string, careProvided: 'none' | 'partial', reason = 'Consulta declarada incompleta'): DeclareIncompleteResponse {
  const c = own(folio, doctor);
  applyWindow(c);
  return declare(c, careProvided, 'doctor', reason, doctor === DOCTOR ? DOCTOR_NAME : 'Dra. Demo Dos');
}

export function declareIncompleteByReception(folio: string, careProvided: 'none' | 'partial', reason = 'Consulta declarada incompleta'): DeclareIncompleteResponse {
  const c = cases.get(folio);
  if (!c) throw new AppError('VALIDATION_ERROR');
  applyWindow(c);
  return declare(c, careProvided, 'receptionist', reason, 'Recepción Demo');
}

export function receptionInProgress(): ReceptionInProgressItem[] {
  // D-140: a paid consultation with an arrival that the doctor never started is listed too, with startedAt null, while its 24-hour window is open xd
  return [...cases.values()]
    .filter((c) => c.state === 'in_progress' || (c.state === 'none' && c.arrived && c.status === 2 && now() < c.startMs + 24 * HOUR))
    .map((c) => ({
      folio: c.folio, patient: c.patient, doctor: c.doctor === DOCTOR ? DOCTOR_NAME : 'Dra. Demo Dos', room: 'Consultorio 1', startAt: toOffsetIso(new Date(c.startMs)),
      startedAt: c.state === 'none' ? null : toOffsetIso(new Date(c.startedMs ?? now())), arrivedAt: c.arrived ? toOffsetIso(new Date(c.startMs - 5 * 60_000)) : null,
      windowEndsAt: toOffsetIso(new Date(c.startMs + 24 * HOUR)), canDeclare: c.state === 'none' ? now() >= c.startMs : true,
    }));
}

function view(c: MockCase): PrescriptionView {
  return {
    prescriptionFolio: c.prescriptionFolio!, issuedAt: toOffsetIso(new Date(c.issuedMs!)), appointmentFolio: c.folio, patientId: c.patientId, outcome: c.data.outcome, specialty: 'Medicina general',
    doctor: c.doctor === DOCTOR ? DOCTOR_NAME : 'Dra. Demo Dos', doctorLicense: 'CED-0000001', patient: c.patient, patientAgeYears: c.age, weightKg: c.data.weightKg, heightM: c.data.heightM,
    findings: c.data.findings, diagnosis: c.data.diagnosis ?? '', treatment: c.data.treatment ?? '', treatmentDuration: c.data.treatmentDuration ?? '', observations: c.data.observations,
    medications: c.data.medications as MedicationLine[], services: c.data.services as ServiceLine[], allergies: c.allergies.map((description, i) => ({ lineNumber: i + 1, description })),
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

// ---- 041 (block 4): the doctor's profile, the patient record inside the D-24 window, the result of a service and the incomplete case. The mock follows the same checks and
// codes as usp_perfil_doctor, usp_expediente_doctor, usp_resultado_servicio_doctor and usp_caso_incompleto_doctor; it does not prove them (espanol/DB/pruebas does) xd

const localDay = (ms: number) => toOffsetIso(new Date(ms)).slice(0, 10);

export function doctorProfile(identifier: string, schedule: DoctorProfile['schedule'], overrides: Partial<DoctorProfile> = {}): DoctorProfile {
  // Only the seeded doctor has a fixed profile; a registered one is completed from the identity mock by the route (overrides) xd
  return {
    identifier, fullName: DOCTOR_NAME, specialty: 'Medicina general', license: 'CED-0000001', curp: 'DEUD800101HDFMNN09', employeeNumber: 'EMP-0002', hiredOn: '2018-03-01', seesMinors: false,
    email: 'dr.uno@hospital.demo', phone: '5551234567', schedule, specialtyId: 1, ...overrides,
  };
}

// D-24: a paid, not yet closed appointment of this doctor with the patient, from 24 hours before its start to its start + 24 hours. Closing (6), canceling or a no-show end it
// because the status is no longer 2; an incomplete one (8) is also out. Returns the end of the window or null xd
// D-131: a paid appointment with no check-in and nothing started is an effective No-show (7) from start + 15 minutes, as fn_estado_efectivo_cita reads it xd
const effectiveNoShow = (c: MockCase) => c.status === 2 && !c.arrived && c.state === 'none' && now() > c.startMs + 15 * 60_000;

function windowEnd(doctor: string, patientId: number): number | null {
  const open = [...cases.values()]
    .filter((c) => c.doctor === doctor && c.patientId === patientId && c.status === 2 && !effectiveNoShow(c) && now() >= c.startMs - 24 * HOUR && now() < c.startMs + 24 * HOUR)
    .sort((a, b) => a.startMs - b.startMs);
  return open.length === 0 ? null : open[0]!.startMs + 24 * HOUR;
}

// Fixed history of attended and incomplete consultations of the demo patients, relative to now. The prescription of another doctor never shows its folio or diagnosis (D-142, D-114) xd
interface HistoryRow { patientId: number; folio: string; daysAgo: number; doctorIdentifier: string; doctor: string; specialty: string; status: 6 | 8; prescriptionFolio: string | null; diagnosis: string | null }
const OTHER_DOCTOR = { identifier: 'DOC-CAR-00001', name: 'Dra. Demo Cinco', specialty: 'Cardiología' };
const fixedRecordHistory = (): HistoryRow[] => [
  { patientId: 1, folio: 'CIT-2026-000801', daysAgo: 10, doctorIdentifier: DOCTOR, doctor: DOCTOR_NAME, specialty: 'Medicina general', status: 6, prescriptionFolio: 'RCT-2026-000801', diagnosis: 'Faringitis aguda' },
  { patientId: 1, folio: 'CIT-2026-000802', daysAgo: 20, doctorIdentifier: OTHER_DOCTOR.identifier, doctor: OTHER_DOCTOR.name, specialty: OTHER_DOCTOR.specialty, status: 6, prescriptionFolio: 'RCT-2026-000802', diagnosis: 'Hipertensión arterial' },
  { patientId: 1, folio: 'CIT-2026-000803', daysAgo: 30, doctorIdentifier: DOCTOR, doctor: DOCTOR_NAME, specialty: 'Medicina general', status: 6, prescriptionFolio: 'RCT-2026-000803', diagnosis: 'Control de rutina' },
  { patientId: 1, folio: 'CIT-2026-000804', daysAgo: 45, doctorIdentifier: DOCTOR, doctor: DOCTOR_NAME, specialty: 'Medicina general', status: 6, prescriptionFolio: 'RCT-2026-000804', diagnosis: 'Lumbalgia' },
  { patientId: 1, folio: 'CIT-2026-000805', daysAgo: 5, doctorIdentifier: OTHER_DOCTOR.identifier, doctor: OTHER_DOCTOR.name, specialty: OTHER_DOCTOR.specialty, status: 8, prescriptionFolio: null, diagnosis: null },
  { patientId: 2, folio: 'CIT-2026-000806', daysAgo: 15, doctorIdentifier: 'DOC-PED-00001', doctor: 'Dra. Demo Tres', specialty: 'Pediatría', status: 6, prescriptionFolio: 'RCT-2026-000806', diagnosis: 'Control de niño sano' },
];

interface ServiceRow { patientId: number; requestId: number; service: string; laboratory: string; daysAgo: number; hasResult: boolean }
const fixedServices = (): ServiceRow[] => [
  { patientId: 1, requestId: 701, service: 'Química sanguínea', laboratory: 'Laboratorio de Servicios generales', daysAgo: 3, hasResult: true },
  { patientId: 1, requestId: 702, service: 'Electrocardiograma', laboratory: 'Laboratorio de Cardiología', daysAgo: 12, hasResult: true },
  { patientId: 1, requestId: 703, service: 'Química sanguínea', laboratory: 'Laboratorio de Servicios generales', daysAgo: 40, hasResult: true },
  { patientId: 1, requestId: 704, service: 'Química sanguínea', laboratory: 'Laboratorio de Servicios generales', daysAgo: 80, hasResult: false },
  { patientId: 2, requestId: 705, service: 'Vacunación infantil', laboratory: 'Laboratorio de Pediatría', daysAgo: 20, hasResult: true },
];

const DEMO_BIRTH: Record<number, string> = { 1: '1990-05-15', 2: '2018-03-10', 3: '1985-01-01' };
const ageOn = (birth: string) => {
  const t = new Date(Date.now() - 6 * HOUR);
  const [y, m, d] = birth.split('-').map(Number) as [number, number, number];
  return t.getUTCFullYear() - y - (t.getUTCMonth() + 1 < m || (t.getUTCMonth() + 1 === m && t.getUTCDate() < d) ? 1 : 0);
};

const SOURCE_TEXT = { patient: 'Reportado por el paciente', guardian: 'Reportado por el tutor', doctor: 'Registrado por el médico en consulta' } as const;
const num = (n: number) => String(Number(n.toFixed(2)));

// The record of one appointment of this doctor (UI-D03; D-24, D-122, D-142), in the front contract of Diego's branch. It follows usp_expediente_doctor: a folio that does not exist or is
// not this doctor's is RECORD_APPOINTMENT_NOT_FOUND (51310); the doctor's own appointment is open only while it is paid (status 2) from 24 hours before its start until the clinical
// window ends, else RECORD_NOT_OPEN (51311). It does not prove the database (espanol/DB/pruebas does). @param date a local day YYYY-MM-DD, or null for the last three attended xd
export function doctorPatientFile(doctor: string, folio: string, date: string | null): DoctorPatientFile {
  const c = cases.get(folio);
  if (!c || c.doctor !== doctor) throw new AppError('RECORD_APPOINTMENT_NOT_FOUND');
  const open = c.status === 2 && !effectiveNoShow(c) && now() >= c.startMs - 24 * HOUR && now() < c.startMs + 24 * HOUR;
  if (!open) throw new AppError('RECORD_NOT_OPEN');
  const patientId = c.patientId;
  const demo = listDemoPatients().find((p) => p.id === patientId);
  if (!demo) throw new AppError('RECORD_APPOINTMENT_NOT_FOUND');
  const rec = health.recordOf(patientId);
  const live: HistoryRow[] = [...cases.values()]
    .filter((x) => x.patientId === patientId && (x.status === 6 || x.status === 8))
    .map((x) => ({
      patientId, folio: x.folio, daysAgo: (now() - x.startMs) / (24 * HOUR), doctorIdentifier: x.doctor, doctor: x.doctor === DOCTOR ? DOCTOR_NAME : 'Dra. Demo Dos', specialty: 'Medicina general',
      status: x.status === 6 ? (6 as const) : (8 as const), prescriptionFolio: x.prescriptionFolio, diagnosis: x.status === 6 ? x.data.diagnosis : null,
    }));
  const all = [...fixedRecordHistory().filter((h) => h.patientId === patientId), ...live].sort((a, b) => a.daysAgo - b.daysAgo);
  const startMsOf = (h: HistoryRow) => Date.now() - h.daysAgo * 24 * HOUR;
  let rows: HistoryRow[];
  if (date !== null) {
    rows = all.filter((h) => localDay(startMsOf(h)) === date);
  } else {
    // PROVISIONAL (D-122, critique C5): the last three attended (status 6) plus any incomplete one (8) that falls inside that span, labeled and never counted xd
    const attended = all.filter((h) => h.status === 6).slice(0, 3);
    const oldest = attended.length === 3 ? attended[2]!.daysAgo : Number.POSITIVE_INFINITY;
    rows = all.filter((h) => (h.status === 6 ? attended.includes(h) : h.daysAgo <= oldest));
  }
  const consultations: DoctorPatientFile['consultations'] = rows.map((h) => {
    const own = h.doctorIdentifier === doctor && h.status === 6;
    return {
      appointmentFolio: h.folio, startAt: toOffsetIso(new Date(startMsOf(h))), specialty: h.specialty, doctor: h.doctor, prescriptionFolio: own ? h.prescriptionFolio : null,
      diagnosis: own ? h.diagnosis : null, status: h.status === 6 ? 'Atendida' : 'Atención incompleta', statusCode: h.status,
    };
  });
  const svcAll = fixedServices().filter((x) => x.patientId === patientId && x.hasResult).sort((a, b) => a.daysAgo - b.daysAgo);
  const svc = date !== null ? svcAll.filter((x) => localDay(Date.now() - x.daysAgo * 24 * HOUR) === date) : svcAll.slice(0, 3);
  const results: DoctorPatientFile['results'] = svc.map((x) => {
    const at = toOffsetIso(new Date(Date.now() - x.daysAgo * 24 * HOUR));
    return {
      requestId: x.requestId, reservationFolio: `SRV-2026-${String(x.requestId).padStart(6, '0')}`, service: x.service, laboratory: x.laboratory, startAt: at, generatedAt: at, version: 1,
      summary: `Resultado simulado de ${x.service}.`, isSimulated: true,
    };
  });
  const healthRows: DoctorPatientFile['health'] = [
    ...rec.allergies.map((a) => ({
      kind: 'allergy' as const, description: a.description,
      source: a.source === 'clinician' ? 'Registrado por el médico en consulta' : a.reportedBy === 'guardian' ? SOURCE_TEXT.guardian : SOURCE_TEXT.patient, recordedAt: a.recordedAt, active: a.active,
    })),
    ...rec.conditions.map((x) => ({ kind: 'condition' as const, description: x.description, source: 'Registrado por el médico en consulta', recordedAt: x.recordedAt, active: x.active })),
    ...rec.measurements.map((m) => ({
      kind: 'measurement' as const,
      description: [m.heightCm === null ? null : `Talla ${num(m.heightCm)} cm`, m.weightKg === null ? null : `${m.heightCm === null ? 'Peso' : 'peso'} ${num(m.weightKg)} kg`].filter((x) => x !== null).join(', '),
      source: m.source === 'clinician' ? SOURCE_TEXT.doctor : m.reportedBy === 'guardian' ? SOURCE_TEXT.guardian : SOURCE_TEXT.patient, recordedAt: m.recordedAt, active: true,
    })),
  ].sort((a, b) => Date.parse(b.recordedAt) - Date.parse(a.recordedAt));
  return {
    header: {
      patientId, fullName: demo.name, birthDate: demo.birthDate, age: ageOn(DEMO_BIRTH[patientId] ?? demo.birthDate), gender: null, bloodType: null, allergyState: rec.allergyState,
      accessUntil: toOffsetIso(new Date(c.startMs + 24 * HOUR)),
    },
    health: healthRows, consultations, results,
  };
}

// Reads one performed service of a patient inside the same window; it never sweeps or writes (a service not yet marked as performed is simply absent, 51302) xd
export function doctorServiceResult(doctor: string, patientId: number, requestId: number): PatientServiceResult {
  if (windowEnd(doctor, patientId) === null || !listDemoPatients().some((p) => p.id === patientId)) throw new AppError('PATIENT_RECORD_NOT_AVAILABLE');
  const row = fixedServices().find((x) => x.requestId === requestId && x.patientId === patientId);
  if (!row || !row.hasResult) throw new AppError('SERVICE_RESULT_NOT_FOUND');
  const at = toOffsetIso(new Date(Date.now() - row.daysAgo * 24 * HOUR));
  return {
    requestId, folio: `SRV-2026-${String(requestId).padStart(6, '0')}`, service: row.service, laboratory: row.laboratory, technician: 'Itzel Barragán Toro', startAt: at, endAt: at, arrivedAt: at,
    generatedAt: at, version: 1, summary: `Resultado simulado de ${row.service}.`, isSimulated: true, reportReference: null, chartData: null,
  };
}

// A case of incomplete care of the doctor's own appointment, with no need for a prescription (D-140). Another doctor's appointment or none is 51019; no case is 51304 xd
export function incompleteCase(folio: string, doctor: string): IncompleteCaseDetail {
  const c = own(folio, doctor);
  applyWindowQuiet(c);
  if (c.status !== 8 || c.incomplete === null) throw new AppError('INCOMPLETE_CASE_NOT_FOUND');
  return {
    folio: c.folio, declaredBy: c.incomplete.by, declaredByName: c.incomplete.byName, declaredAt: toOffsetIso(new Date(c.incomplete.atMs)), reason: c.incomplete.reason,
    careProvided: c.incomplete.careProvided, caseState: 'awaiting_choice',
  };
}

// A read applies the window without throwing (the case the sweep would open exists once the window passed with the consultation started) xd
function applyWindowQuiet(c: MockCase): void {
  try {
    applyWindow(c);
  } catch {
    // the window closed: the case is now open, which is what the caller reads xd
  }
}
