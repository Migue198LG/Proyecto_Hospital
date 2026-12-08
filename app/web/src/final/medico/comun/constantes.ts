// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Windows the doctor's pages read: there is no range endpoint, so each page loads day by day. xd

/** Days back that «Consultas» (Anteriores) and «Recetas» read. xd */
export const PAST_DAYS = 30;
/** Days ahead that the cancellation requests read. xd */
export const AHEAD_DAYS = 30;
/** Hours of the clinical window of a started consultation (D-57) and of the record opening before a paid appointment (D-24). xd */
export const WINDOW_HOURS = 24;

/** Text shown where the API has no endpoint yet; such a section never shows simulated data. xd */
export const UNAVAILABLE = 'Esta función todavía no está disponible.';
