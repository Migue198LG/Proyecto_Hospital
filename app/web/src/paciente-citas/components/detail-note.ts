// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// The explanation under the detail of an appointment, one per status.
import { addHours } from '../../ui/days.js';
import { formatDateTime, formatTime } from '../../ui/format.js';
import { firstName, type Appointment } from '../../paciente-comun/records.js';
import { caseOf, refundOf, replacementOf } from '../state.js';

export function detailNote(a: Appointment): string {
  const kid = !a.person.isOwn;
  const name = firstName(a.person);
  const window = `${formatTime(addHours(a.startAt, -0.25))} y ${formatTime(addHours(a.startAt, 0.25))}`;
  switch (a.statusNo) {
    case 1:
    case 2:
      return kid
        ? `Registre la llegada en recepción entre ${window}, con la identificación oficial de quien acompaña a ${name}.`
        : `Registre su llegada en recepción entre ${window}, con una identificación oficial. Después de las ${formatTime(addHours(a.startAt, 0.25))} el sistema marca la cita como «No acudió» y no hay reembolso.`;
    case 3:
      return 'La cita no se pagó dentro del plazo de 8 horas y el sistema la canceló; el horario quedó libre. Puede agendar una consulta nueva cuando quiera.';
    case 4:
      return `Canceló en línea antes del inicio de la cita.${refundOf(a.folio) ? ' El reembolso se procesa en línea; siga el avance en «Seguimiento de reembolsos».' : ''}`;
    case 5:
      return 'Cuando el médico cancela, le corresponde el reembolso del 100%, que se procesa en línea. Siga el reembolso en «Seguimiento de reembolsos».';
    case 6:
      return 'La receta se le entregó impresa al terminar la consulta. En caja se busca por su folio.';
    case 7: {
      const r = replacementOf(a.folio);
      const base = 'No hubo registro de llegada en los 15 minutos de tolerancia. Una cita con «No acudió» no tiene reembolso.';
      return r ? `${base} Puede agendar una reposición sin costo de la misma especialidad hasta el ${formatDateTime(r.deadline).toLowerCase()}.` : base;
    }
    default: {
      const open = caseOf(a.folio)?.item.state === 'available';
      return open
        ? `La consulta${kid ? ` de ${name}` : ''} no se pudo completar. ${kid ? 'Como tutor o tutora, usted elige' : 'Elija'} seguimiento o reembolso en «Ver caso».`
        : 'La consulta no se pudo completar. La consulta original no se reanuda.';
    }
  }
}
