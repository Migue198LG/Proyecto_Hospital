// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// In-memory implementation of the patient record and the catalog change log for USE_MOCKS=true (lane administracion-revision): fictional data that follows the
// rules of 030_administracion_revision.sql closely enough to try the screens and to test the routes (the sale voids and the review queue were withdrawn by 035).
// Mock answers do NOT prove the real behavior: that is espanol/DB/pruebas/prueba_administracion_revision.sql. Never used with a database. xd
import type { CatalogChangeLogItem, LogPage, PatientRecord } from '../shared/contract.js';
import { AppError } from './errors.js';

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
  if (id !== 1) throw new AppError('PATIENT_RECORD_NOT_FOUND');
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
