// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory implementation of the sale void requests, the review queue, the patient record and the catalog change log for USE_MOCKS=true (lane
// administracion-revision): fictional data that follows the rules of 030_administracion_revision.sql closely enough to try the screens and to test the
// routes. Mock answers do NOT prove the real behavior: that is espanol/DB/pruebas/prueba_administracion_revision.sql. Never used with a database. xd
import type {
  CashierVoidRequestItem, CatalogChangeLogItem, LogPage, PatientRecord, ReviewQueueItem, ReviewQueueKind, SaleIncidentReviewResult, VoidDecisionInput, VoidDecisionResult,
  VoidRequestCreated, VoidRequestInput,
} from '../shared/contract.js';
import { AppError } from './errors.js';

interface MockSale { folio: string; cashier: string; total: number }
interface MockRequest {
  id: number; saleFolio: string; requester: string; requestedAt: string; reason: string; evidence: string | null;
  status: 'pending' | 'approved' | 'rejected'; decidedBy: string | null; decidedAt: string | null; decisionReason: string | null;
}
interface MockIncident { id: number; saleFolio: string; reporter: string; at: string; description: string; status: 'open' | 'reviewed'; reviewReason: string | null }

let sales: MockSale[] = [];
let requests: MockRequest[] = [];
let incidents: MockIncident[] = [];
let catalogLog: CatalogChangeLogItem[] = [];
let tick = 0;

const YEAR = 2026;
const now = () => `2026-12-05T${String(10 + Math.floor(tick / 60)).padStart(2, '0')}:${String(tick++ % 60).padStart(2, '0')}:00-06:00`;
const folioOf = (r: MockRequest) => `ANU-${YEAR}-${String(r.id).padStart(6, '0')}`;

export function resetAdminReviewMock(): void {
  tick = 0;
  sales = [
    { folio: 'VTA-2026-000001', cashier: 'CAJ-00001', total: 91 },
    { folio: 'VTA-2026-000002', cashier: 'CAJ-00001', total: 45.5 },
    { folio: 'VTA-2026-000003', cashier: 'CAJ-00002', total: 120 },
  ];
  requests = [];
  incidents = [{ id: 1, saleFolio: 'VTA-2026-000001', reporter: 'CAJ-00001', at: '2026-12-04T09:00:00-06:00', description: 'Faltó una pieza al contar los medicamentos', status: 'open', reviewReason: null }];
  catalogLog = [
    { logId: 2, loggedAt: '2026-12-04T11:00:00-06:00', entity: 'service', entityId: 2, entityName: 'Análisis de sangre', operation: 'update', field: 'price', previousValue: '180.00', newValue: '190.00', actor: 'ADM-00001', reason: null },
    { logId: 1, loggedAt: '2026-12-04T10:00:00-06:00', entity: 'service', entityId: 3, entityName: 'Electrocardiograma', operation: 'update', field: 'active', previousValue: '1', newValue: '0', actor: 'ADM-00001', reason: null },
  ];
}
resetAdminReviewMock();

const clean = (v: string): string => v.replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, '');
const latest = (saleFolio: string) => requests.filter((r) => r.saleFolio === saleFolio).sort((a, b) => b.id - a.id)[0];

export function requestVoid(identifier: string, input: VoidRequestInput): VoidRequestCreated {
  const reason = clean(input.reason);
  const evidence = input.evidence === undefined || input.evidence === null ? null : clean(input.evidence) || null;
  if (reason === '' || reason.length > 300 || (evidence !== null && evidence.length > 300) || !/^VTA-\d{4}-\d{6}$/.test(input.saleFolio)) throw new AppError('VOID_REQUEST_INVALID');
  const sale = sales.find((s) => s.folio === input.saleFolio);
  if (!sale || sale.cashier !== identifier) throw new AppError('VOID_SALE_NOT_FOUND');
  const last = latest(sale.folio);
  if (last?.status === 'pending') throw new AppError('VOID_REQUEST_PENDING');
  if (last?.status === 'approved') throw new AppError('SALE_ALREADY_VOIDED');
  const r: MockRequest = { id: requests.length + 1, saleFolio: sale.folio, requester: identifier, requestedAt: now(), reason, evidence, status: 'pending', decidedBy: null, decidedAt: null, decisionReason: null };
  requests.push(r);
  return { requestId: r.id, folio: folioOf(r), saleFolio: r.saleFolio, status: 'pending', requestedAt: r.requestedAt };
}

export function listOwnVoids(identifier: string, page: number, pageSize: number): LogPage<CashierVoidRequestItem> {
  const own = requests.filter((r) => r.requester === identifier).sort((a, b) => b.id - a.id);
  const items = own.slice((page - 1) * pageSize, page * pageSize).map((r): CashierVoidRequestItem => ({
    requestId: r.id, folio: folioOf(r), saleFolio: r.saleFolio, saleTotal: sales.find((s) => s.folio === r.saleFolio)!.total, requestedAt: r.requestedAt, reason: r.reason,
    evidence: r.evidence, status: r.status, decidedAt: r.decidedAt, decisionReason: r.decisionReason,
  }));
  return { total: own.length, page, pageSize, items };
}

export function decideVoid(identifier: string, folio: string, input: VoidDecisionInput): VoidDecisionResult {
  const reason = clean(input.reason);
  if ((input.decision !== 'approved' && input.decision !== 'rejected') || reason === '' || reason.length > 500) throw new AppError('REVIEW_DECISION_INVALID');
  const r = requests.find((x) => folioOf(x) === folio);
  if (!r) throw new AppError('VOID_REQUEST_NOT_FOUND');
  if (r.status !== 'pending') throw new AppError('VOID_REQUEST_DECIDED');
  if (r.requester === identifier) throw new AppError('VOID_DECIDER_IS_REQUESTER');
  r.status = input.decision;
  r.decidedBy = identifier;
  r.decidedAt = now();
  r.decisionReason = reason;
  return { requestId: r.id, folio, saleFolio: r.saleFolio, status: input.decision, decidedAt: r.decidedAt, decisionReason: reason, saleVoided: latest(r.saleFolio)?.status === 'approved' };
}

function queueRows(): ReviewQueueItem[] {
  const voids = requests.filter((r) => r.status === 'pending').map((r): ReviewQueueItem => ({
    kind: 'void_request', kindLabel: 'Anulación de venta', referenceId: r.id, folio: folioOf(r), createdAt: r.requestedAt, description: r.reason, occurrences: 1, status: 'pending',
    saleFolio: r.saleFolio, saleTotal: sales.find((s) => s.folio === r.saleFolio)!.total, requester: r.requester, evidence: r.evidence,
  }));
  const open = incidents.filter((i) => i.status === 'open').map((i): ReviewQueueItem => ({
    kind: 'sale_incident', kindLabel: 'Incidencia de venta', referenceId: i.id, folio: null, createdAt: i.at, description: i.description, occurrences: 1, status: 'open',
    saleFolio: i.saleFolio, saleTotal: sales.find((s) => s.folio === i.saleFolio)!.total, requester: i.reporter, evidence: null,
  }));
  const repeated: ReviewQueueItem = {
    kind: 'custom_service_repeat', kindLabel: 'Servicio personalizado repetido', referenceId: 7, folio: null, createdAt: '2026-12-03T12:00:00-06:00', description: 'limpieza especial', occurrences: 3,
    status: 'repeated', saleFolio: null, saleTotal: null, requester: null, evidence: null,
  };
  return [...voids, ...open, repeated].sort((a, b) => (a.createdAt < b.createdAt ? 1 : a.createdAt > b.createdAt ? -1 : 0));
}

export function reviewQueue(type: ReviewQueueKind | null, page: number, pageSize: number): LogPage<ReviewQueueItem> {
  const rows = queueRows().filter((r) => type === null || r.kind === type);
  return { total: rows.length, page, pageSize, items: rows.slice((page - 1) * pageSize, page * pageSize) };
}

export function reviewIncident(_identifier: string, id: number, reasonText: string): SaleIncidentReviewResult {
  const reason = clean(reasonText);
  if (reason === '' || reason.length > 500) throw new AppError('REVIEW_DECISION_INVALID');
  const inc = incidents.find((i) => i.id === id);
  if (!inc) throw new AppError('SALE_INCIDENT_NOT_FOUND');
  if (inc.status !== 'open') throw new AppError('SALE_INCIDENT_REVIEWED');
  inc.status = 'reviewed';
  inc.reviewReason = reason;
  return { incidentId: id, status: 'reviewed', reviewedAt: now(), reviewReason: reason };
}

// The in-progress consultation shows only the fixed text and an incomplete one only its case data (D-42): the mock has no clinical content to leak xd
export function patientRecord(id: number): PatientRecord {
  if (id !== 1) throw new AppError('PATIENT_RECORD_NOT_FOUND');
  return {
    header: { patientId: 1, fullName: 'Paciente Demo Uno', birthDate: '1985-05-05', age: 41, gender: null, email: 'paciente.demo@correo.demo', phone: null, bloodType: 'O+', hasAccount: true, active: true },
    health: [{ kind: 'allergy', description: 'Penicilina', source: 'Registrado por el médico en consulta', recordedAt: '2026-11-01T10:00:00-06:00', active: true }],
    appointments: [
      { appointmentId: 1, folio: 'CIT-2026-000001', startAt: '2026-12-05T10:00:00-06:00', doctor: 'Dr. Demo', specialty: 'Medicina general', status: 'Pagada pendiente por atender', statusCode: 2, price: 500,
        consultationState: 'in_progress', consultationNote: 'Consulta en curso — visible solo para el médico asignado', prescriptionFolio: null, caseDeclaredBy: null, careProvided: null, patientChoice: null, caseState: null },
      { appointmentId: 2, folio: 'CIT-2026-000002', startAt: '2026-11-20T10:00:00-06:00', doctor: 'Dr. Demo', specialty: 'Medicina general', status: 'Atendida', statusCode: 6, price: 500,
        consultationState: 'issued', consultationNote: null, prescriptionFolio: 'REC-2026-000001', caseDeclaredBy: null, careProvided: null, patientChoice: null, caseState: null },
    ],
    prescriptions: [{ prescriptionId: 1, folio: 'REC-2026-000001', appointmentFolio: 'CIT-2026-000002', issuedAt: '2026-11-20T11:00:00-06:00', doctor: 'Dr. Demo', weightKg: 70, heightCm: 170, findings: 'Sin hallazgos', diagnosis: 'Faringitis', treatment: 'Reposo', treatmentDuration: '7 días', notes: null }],
    prescriptionLines: [{ prescriptionFolio: 'REC-2026-000001', kind: 'medication', lineNumber: 1, itemText: 'Paracetamol 500 mg', instructions: 'Una tableta cada 8 horas' }],
    services: [],
    payments: [{ kind: 'consultation_payment', reference: 'CIT-2026-000002', amount: 500, occurredAt: '2026-11-18T09:00:00-06:00', status: 'paid' }],
    sales: [{ folio: 'VTA-2026-000001', soldAt: '2026-12-01T12:00:00-06:00', cashierId: 'CAJ-00001', total: 91, voided: latest('VTA-2026-000001')?.status === 'approved' }],
  };
}

export function catalogChanges(f: { from: string | null; to: string | null; serviceId: number | null; page: number; pageSize: number }): LogPage<CatalogChangeLogItem> {
  const rows = catalogLog.filter((r) => (f.from === null || r.loggedAt.slice(0, 10) >= f.from) && (f.to === null || r.loggedAt.slice(0, 10) <= f.to) && (f.serviceId === null || r.entityId === f.serviceId));
  return { total: rows.length, page: f.page, pageSize: f.pageSize, items: rows.slice((f.page - 1) * f.pageSize, f.page * f.pageSize) };
}
