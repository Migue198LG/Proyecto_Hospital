// Owner: team front-paciente (UI-P04). xd
// Formats the 20-digit línea de captura in groups of four. xd
export function groupReference(reference: string): string {
  return reference.replace(/\s+/g, '').replace(/(.{4})(?=.)/g, '$1 ');
}
