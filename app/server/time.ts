// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The hospital works in a fixed -06:00 offset (no daylight saving). xd
const OFFSET_MS = -6 * 60 * 60 * 1000;

export function toOffsetIso(d: Date): string {
  return new Date(d.getTime() + OFFSET_MS).toISOString().replace(/\.\d{3}Z$/, '-06:00');
}
