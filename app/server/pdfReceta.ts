// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// PDF of the prescription the doctor issued (D-142, D-90) with pdfkit, in its own file: the other PDFs of the server live in pdf.ts. The content is PROVISIONAL (MED-09):
// folio, issue date, patient and age, doctor and professional license, findings, diagnosis, treatment and its duration, medications with their instructions,
// the indicated services as plain text (D-77), and observations. It only prints what the database froze at closure; it reads nothing else. xd
import PDFDocument from 'pdfkit';
import type { PrescriptionView } from '../shared/contract.js';

const MARGIN = 54;

function section(doc: PDFKit.PDFDocument, title: string, body: string | null): void {
  if (body === null || body.trim() === '') return;
  doc.moveDown(0.8).font('Helvetica-Bold').fontSize(11).text(title);
  doc.font('Helvetica').fontSize(11).text(body, { align: 'left' });
}

// Renders the prescription to memory; the route sends it with the attachment headers xd
export function renderPrescriptionPdf(p: PrescriptionView): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({ size: 'LETTER', margin: MARGIN, info: { Title: `Receta ${p.prescriptionFolio}`, Author: 'Hospital' } });
    const chunks: Buffer[] = [];
    doc.on('data', (c: Buffer) => chunks.push(c));
    doc.on('end', () => resolve(Buffer.concat(chunks)));
    doc.on('error', reject);

    doc.font('Helvetica-Bold').fontSize(18).text('Receta médica', { align: 'center' });
    doc.moveDown(0.5).font('Helvetica').fontSize(11);
    doc.text(`Folio: ${p.prescriptionFolio}`);
    doc.text(`Fecha de emisión: ${p.issuedAt.replace('T', ' ').slice(0, 16)}`);
    doc.text(`Cita: ${p.appointmentFolio}   Especialidad: ${p.specialty}`);
    doc.moveDown(0.5);
    doc.text(`Paciente: ${p.patient}   Edad: ${p.patientAgeYears} años`);
    if (p.weightKg !== null || p.heightM !== null) {
      doc.text(`Peso: ${p.weightKg !== null ? `${p.weightKg} kg` : '-'}   Estatura: ${p.heightM !== null ? `${p.heightM} m` : '-'}`);
    }
    doc.text(`Médico: ${p.doctor}   Cédula profesional: ${p.doctorLicense}`);

    // Section order of D-77: findings, diagnosis, treatment, medications, services, observations xd
    section(doc, 'Hallazgos', p.findings);
    section(doc, 'Diagnóstico', p.diagnosis);
    section(doc, 'Tratamiento', `${p.treatment}\nDuración: ${p.treatmentDuration}`);
    doc.moveDown(0.8).font('Helvetica-Bold').fontSize(11).text('Medicamentos');
    doc.font('Helvetica').fontSize(11);
    if (p.medications.length === 0) doc.text('Sin medicamentos.');
    p.medications.forEach((m, i) => doc.text(`${i + 1}. ${m.text} - ${m.instructions}`));
    if (p.services.length > 0) {
      doc.moveDown(0.8).font('Helvetica-Bold').text('Servicios indicados');
      doc.font('Helvetica');
      p.services.forEach((s, i) => doc.text(`${i + 1}. ${s.text} - ${s.indication}`));
    }
    section(doc, 'Observaciones', p.observations === null || p.observations.trim() === '' ? 'Sin observaciones' : p.observations);
    doc.end();
  });
}
