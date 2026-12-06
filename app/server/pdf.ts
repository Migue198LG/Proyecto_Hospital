// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Shared PDF helpers built on pdfkit (provisional reading of the rest of Q-4, PD-6 and PD-7: a server-side library, D-90). The appointment receipt uses them
// first; any other PDF (prescription, service receipt, results) reuses renderPdf, pdfHeader and pdfFieldTable. Content is never compressed so a test can
// read the text back, and no clinical field is added here: the callers decide what goes in xd
import PDFDocument from 'pdfkit';

export type PdfField = readonly [label: string, value: string];

// Builds a one-document PDF in memory; the callback draws on the document and the result is the whole file xd
export function renderPdf(title: string, build: (doc: PDFKit.PDFDocument) => void): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({ size: 'A4', margin: 50, compress: false, info: { Title: title, Creator: 'Hospital' } });
    const chunks: Buffer[] = [];
    doc.on('data', (c: Buffer) => chunks.push(c));
    doc.on('end', () => resolve(Buffer.concat(chunks)));
    doc.on('error', reject);
    try {
      build(doc);
      doc.end();
    } catch (e) {
      reject(e);
    }
  });
}

// Title block: hospital name, the document title and an optional subtitle (for example the folio), then a rule xd
export function pdfHeader(doc: PDFKit.PDFDocument, title: string, subtitle?: string): void {
  doc.font('Helvetica-Bold').fontSize(10).fillColor('#555555').text('Hospital', { align: 'left' });
  doc.font('Helvetica-Bold').fontSize(20).fillColor('#111111').text(title);
  if (subtitle) doc.font('Helvetica').fontSize(12).fillColor('#333333').text(subtitle);
  doc.moveDown(0.5);
  const y = doc.y;
  doc.moveTo(doc.page.margins.left, y).lineTo(doc.page.width - doc.page.margins.right, y).strokeColor('#999999').lineWidth(0.5).stroke();
  doc.moveDown(0.8).fillColor('#111111');
}

// Two-column table of label and value, one row per field; long values wrap inside the value column xd
export function pdfFieldTable(doc: PDFKit.PDFDocument, rows: readonly PdfField[], labelWidth = 170): void {
  const left = doc.page.margins.left;
  const valueWidth = doc.page.width - doc.page.margins.right - left - labelWidth;
  for (const [label, value] of rows) {
    const y = doc.y;
    doc.font('Helvetica-Bold').fontSize(10).text(label, left, y, { width: labelWidth - 10 });
    const labelEnd = doc.y;
    doc.font('Helvetica').fontSize(10).text(value, left + labelWidth, y, { width: valueWidth });
    doc.x = left;
    doc.y = Math.max(labelEnd, doc.y) + 6;
  }
}

// Small note at the end of the content xd
export function pdfNote(doc: PDFKit.PDFDocument, text: string): void {
  doc.moveDown(1).font('Helvetica-Oblique').fontSize(9).fillColor('#555555').text(text, doc.page.margins.left, doc.y).fillColor('#111111');
}
