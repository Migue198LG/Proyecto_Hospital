// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory implementation of the patient record and the catalog change log for USE_MOCKS=true (lane administracion-revision): fictional data that follows the
// rules of 030_administracion_revision.sql closely enough to try the screens and to test the routes (the sale voids and the review queue were withdrawn by 035).
// Mock answers do NOT prove the real behavior: that is espanol/DB/pruebas/prueba_administracion_revision.sql. Never used with a database. xd
import type { AdminPersonSearch, CatalogChangeLogItem, GuardianLink, LogPage, PatientRecord, WalkInRecord } from '../shared/contract.js';
import { AppError } from './errors.js';
import { ageOn, allPatientCards, findPatientCard } from './mocks.js';

let catalogLog: CatalogChangeLogItem[] = [];

export function resetAdminReviewMock(): void {
  catalogLog = [
    { logId: 2, loggedAt: '2026-12-04T11:00:00-06:00', entity: 'service', entityId: 2, entityName: 'Análisis de sangre', operation: 'update', field: 'price', previousValue: '180.00', newValue: '190.00', actor: 'ADM-00001', reason: null },
    { logId: 1, loggedAt: '2026-12-04T10:00:00-06:00', entity: 'service', entityId: 3, entityName: 'Electrocardiograma', operation: 'update', field: 'active', previousValue: '1', newValue: '0', actor: 'ADM-00001', reason: null },
  ];
}
resetAdminReviewMock();

// The in-progress consultation shows only the fixed text and an incomplete one only its case data (D-42): the mock has no clinical content to leak xd
export function patientRecord(id: number): PatientRecord {
  if (id !== 1) {
    // Any other patient of the single list (block 5) opens a bare record, so a search result can always be opened; patient 1 keeps the full demo record xd
    const card = findPatientCard(id);
    if (!card) throw new AppError('PATIENT_RECORD_NOT_FOUND');
    return {
      header: { patientId: card.id, fullName: card.name, birthDate: card.birthDate, age: ageOn(card.birthDate), gender: card.gender, email: card.email, phone: card.phone, bloodType: null, hasAccount: card.hasAccount, active: card.active },
      health: [], appointments: [], prescriptions: [], prescriptionLines: [], services: [], payments: [], sales: [],
    };
  }
  return {
    header: { patientId: 1, fullName: 'Paciente Demo Uno', birthDate: '1985-05-05', age: 41, gender: null, email: 'paciente.demo@correo.demo', phone: null, bloodType: 'O+', hasAccount: true, active: true },
    health: [{ kind: 'allergy', description: 'Penicilina', source: 'Registrado por el médico en consulta', recordedAt: '2026-11-01T10:00:00-06:00', active: true }],
    appointments: [
      { appointmentId: 1, folio: 'CIT-2026-000001', startAt: '2026-12-05T10:00:00-06:00', doctor: 'Dr. Demo', specialty: 'Medicina general', status: 'Pagada pendiente por atender', statusCode: 2, price: 500,
        consultationState: 'in_progress', consultationNote: 'Consulta en curso — visible solo para el médico asignado', prescriptionFolio: null, caseDeclaredBy: null, careProvided: null, patientChoice: null, caseState: null },
      { appointmentId: 2, folio: 'CIT-2026-000002', startAt: '2026-11-20T10:00:00-06:00', doctor: 'Dr. Demo', specialty: 'Medicina general', status: 'Atendida', statusCode: 6, price: 500,
        consultationState: 'issued', consultationNote: null, prescriptionFolio: 'RCT-2026-000001', caseDeclaredBy: null, careProvided: null, patientChoice: null, caseState: null },
    ],
    prescriptions: [{ prescriptionId: 1, folio: 'RCT-2026-000001', appointmentFolio: 'CIT-2026-000002', issuedAt: '2026-11-20T11:00:00-06:00', doctor: 'Dr. Demo', weightKg: 70, heightCm: 170, findings: 'Sin hallazgos', diagnosis: 'Faringitis', treatment: 'Reposo', treatmentDuration: '7 días', notes: null }],
    prescriptionLines: [{ prescriptionFolio: 'RCT-2026-000001', kind: 'medication', lineNumber: 1, itemText: 'Paracetamol 500 mg', instructions: 'Una tableta cada 8 horas' }],
    services: [],
    payments: [{ kind: 'consultation_payment', reference: 'CIT-2026-000002', amount: 500, occurredAt: '2026-11-18T09:00:00-06:00', status: 'paid' }],
    sales: [{ folio: 'VTA-2026-000001', soldAt: '2026-12-01T12:00:00-06:00', cashierId: 'CAJ-00001', total: 91 }],
  };
}

export function catalogChanges(f: { from: string | null; to: string | null; serviceId: number | null; page: number; pageSize: number }): LogPage<CatalogChangeLogItem> {
  const rows = catalogLog.filter((r) => (f.from === null || r.loggedAt.slice(0, 10) >= f.from) && (f.to === null || r.loggedAt.slice(0, 10) <= f.to) && (f.serviceId === null || r.entityId === f.serviceId));
  return { total: rows.length, page: f.page, pageSize: f.pageSize, items: rows.slice((f.page - 1) * f.pageSize, f.page * f.pageSize) };
}

// ---- Block 6: person search, guardian links and walk-in record (usp_buscar_personas_admin, usp_vinculos_tutor_admin, usp_registro_cliente_sin_cuenta_admin) xd

// Customers without an account: a local list of two until block 7 builds the single store of walk-in customers (D-129: never linked to a patient). PROVISIONAL xd
interface MockWalkIn { id: number; name: string; gender: string; birthDate: string; phone: string | null; email: string | null; guardian: { name: string; relationship: string; phone: string | null; email: string | null } | null; registeredAt: string }
const walkIns: MockWalkIn[] = [
  { id: 1, name: 'Cliente Demo Sin Cuenta', gender: 'female', birthDate: '1980-03-03', phone: '5552001001', email: null, guardian: null, registeredAt: '2026-11-20T10:00:00-06:00' },
  { id: 2, name: 'Menor Demo Sin Cuenta', gender: 'male', birthDate: '2016-06-06', phone: null, email: null, guardian: { name: 'Tutor Demo Presente', relationship: 'Madre', phone: '5552002002', email: 'tutor.demo@correo.demo' }, registeredAt: '2026-11-21T10:00:00-06:00' },
];

const plain = (t: string): string => t.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
const clean = (t: string): string => t.replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, '');

// Same rules as the procedure: 2 to 100 characters after cleaning (else READ_FILTER_INVALID, 51181); name without accents or case, CURP by prefix, e-mail, digits of the telephone; never the internal
// number; at most 20 of each list, ordered by name and then id; both lists always present xd
export function personSearch(q: string): AdminPersonSearch {
  const t = clean(q);
  if (t.length < 2 || t.length > 100) throw new AppError('READ_FILTER_INVALID');
  const needle = plain(t);
  const stripped = t.replace(/[ +-]/g, '');
  const digits = stripped.length >= 2 && /^\d+$/.test(stripped) ? stripped : null;
  const phoneHit = (phone: string | null) => digits !== null && phone !== null && phone.replace(/[ +().-]/g, '').includes(digits);
  const byName = <T extends { fullName: string }>(a: T, b: T) => (a.fullName < b.fullName ? -1 : a.fullName > b.fullName ? 1 : 0);
  const patients = allPatientCards()
    .filter((p) => plain(p.name).includes(needle) || p.curp.toUpperCase().startsWith(t.toUpperCase()) || plain(p.email ?? '').includes(needle) || phoneHit(p.phone))
    .map((p) => ({ patientId: p.id, fullName: p.name, birthDate: p.birthDate, age: ageOn(p.birthDate), curp: p.curp === '' ? null : p.curp, email: p.email, phone: p.phone, hasAccount: p.hasAccount, active: p.active, isMinor: ageOn(p.birthDate) < 18 }))
    .sort((a, b) => byName(a, b) || a.patientId - b.patientId)
    .slice(0, 20);
  const found = walkIns
    .filter((w) => plain(w.name).includes(needle) || plain(w.email ?? '').includes(needle) || phoneHit(w.phone))
    .map((w) => ({ customerId: w.id, fullName: w.name, birthDate: w.birthDate, age: ageOn(w.birthDate), phone: w.phone, email: w.email, guardianName: w.guardian?.name ?? null, registeredAt: w.registeredAt }))
    .sort((a, b) => byName(a, b) || a.customerId - b.customerId)
    .slice(0, 20);
  return { patients, walkIns: found };
}

// Active links only, read from the single patient list: a guardian is found by its name (the mock keeps the guardian's account, not its patient id). Ordered like the procedure: active first, newest first xd
export function guardianLinks(patientId: number): Array<Omit<GuardianLink, 'directionLabel' | 'endReasonLabel'>> {
  if (!Number.isInteger(patientId) || patientId < 1) throw new AppError('READ_FILTER_INVALID');
  const me = findPatientCard(patientId);
  if (!me) throw new AppError('PATIENT_RECORD_NOT_FOUND');
  const rows: Array<Omit<GuardianLink, 'directionLabel' | 'endReasonLabel'>> = [];
  for (const m of allPatientCards()) {
    if (!m.guardian) continue;
    const guardianCard = allPatientCards().find((c) => c.name === m.guardian!.name) ?? null;
    const base = { linkId: m.id, minorPatientId: m.id, minorName: m.name, guardianName: m.guardian.name, guardianPatientId: guardianCard?.id ?? null, relationship: m.guardian.relationship, active: true, linkedAt: m.createdAt, endedAt: null, endReason: null };
    if (m.id === patientId) rows.push({ ...base, direction: 'guardian' });
    else if (guardianCard?.id === patientId) rows.push({ ...base, direction: 'minor' });
  }
  return rows.sort((a, b) => Number(b.active) - Number(a.active) || (a.linkedAt < b.linkedAt ? 1 : a.linkedAt > b.linkedAt ? -1 : 0) || b.linkId - a.linkId);
}

// The raw record (no labels; the route adds them): 404 WALK_IN_RECORD_NOT_FOUND for an unknown id; a walk-in is never joined to a patient by name or any other datum (D-129) xd
export function walkInRecord(id: number): Omit<WalkInRecord, never> {
  const w = walkIns.find((x) => x.id === id);
  if (!w) throw new AppError('WALK_IN_RECORD_NOT_FOUND');
  return {
    header: {
      customerId: w.id, fullName: w.name, gender: w.gender, genderLabel: null, birthDate: w.birthDate, age: ageOn(w.birthDate), phone: w.phone, email: w.email,
      guardianName: w.guardian?.name ?? null, guardianRelationship: w.guardian?.relationship ?? null, guardianPhone: w.guardian?.phone ?? null, guardianEmail: w.guardian?.email ?? null,
      registeredBy: 'REC-00001', registeredAt: w.registeredAt,
    },
    services: w.id === 1
      ? [{ reservationFolio: 'RSV-2026-000001', serviceRequestId: 1, serviceName: 'Análisis de sangre', laboratory: 'Laboratorio de Servicios generales', unitPrice: 180, quantity: 1, scheduledAt: '2026-12-02T09:00:00-06:00', fulfillment: 'performed', fulfillmentLabel: '', paid: true, resultSummary: 'Resultado entregado' }]
      : [],
    sales: w.id === 1 ? [{ folio: 'VTA-2026-000002', soldAt: '2026-12-01T12:30:00-06:00', cashierId: 'CAJ-00001', total: 91 }] : [],
  };
}
