// UI-D01 Agenda: today (with «Por cerrar» first and the next consultation marked) and the coming week (D-122; D-132).
import { apptRow, Day, esc, frame, note, sameDay } from './marco';
import { appointments, doctor, nowDate, toClose } from './mock';

if (frame('agenda')) {
  const main = document.querySelector<HTMLElement>('main')!;
  const now = nowDate();
  const d = doctor();
  let view: 'hoy' | 'semana' = location.hash === '#semana' ? 'semana' : 'hoy';

  const draw = () => {
    const all = appointments();
    const pc = all.filter(toClose);
    const today = all.filter((a) => sameDay(a.start, now) && !pc.includes(a)).sort((a, b) => a.start.localeCompare(b.start));
    const next = today.find((a) => a.status === 2 && !a.consult && new Date(a.start).getTime() + 120 * 60_000 > now.getTime());
    const pending = today.filter((a) => a.status === 2 && a.consult?.state !== 'closed').length + pc.length;
    const end = new Date(now); end.setDate(end.getDate() + 7); end.setHours(23, 59);
    const week = all.filter((a) => new Date(a.start) > now && !sameDay(a.start, now) && new Date(a.start) <= end && [1, 2].includes(a.status))
      .sort((a, b) => a.start.localeCompare(b.start));
    const days = [...new Set(week.map((a) => a.start.slice(0, 10)))];

    main.innerHTML = `<div class="ptitle"><h1>Agenda</h1>
        <p>${esc(d.specialty)} · consultorio ${esc(d.room)} · ${esc(Day(now, true))}</p></div>
      <div class="tabs" role="tablist" aria-label="Vista de la agenda">
        <button type="button" role="tab" aria-selected="${view === 'hoy'}" data-v="hoy">Hoy</button>
        <button type="button" role="tab" aria-selected="${view === 'semana'}" data-v="semana">Próximos 7 días</button>
      </div>
      ${view === 'hoy' ? `
        <p class="soft" style="margin:0">${pending} ${pending === 1 ? 'consulta pendiente' : 'consultas pendientes'} hoy. Cada consulta dura 2 horas; su disponibilidad es su horario menos las citas agendadas.</p>
        ${pc.length ? note('Tiene una consulta <b>por cerrar</b>: ciérrela o declárela incompleta antes de que acaben las 24 horas desde su inicio; si no, el sistema la deja incompleta.', 'warn') : ''}
        <ul class="rows">${[...pc.map((a) => apptRow(a)), ...today.map((a) => apptRow(a, { next: a === next }))].join('') || '<li><span class="soft">Hoy no tiene citas.</span></li>'}</ul>`
      : days.length ? days.map((k) => `<h2 class="dayh">${esc(Day(k + 'T00:00'))}</h2><ul class="rows">${week.filter((a) => a.start.startsWith(k)).map((a) => apptRow(a)).join('')}</ul>`).join('')
        : `<div class="empty"><h3>Sin citas en los próximos 7 días</h3><p>Cuando un paciente agende con usted, la cita aparecerá aquí.</p></div>`}
      <p class="soft" style="margin:0">El expediente se abre 24 horas antes de una cita pagada. Para no atender una cita, pida su cancelación en «Solicitudes de cancelación».</p>`;
  };
  main.addEventListener('click', (e) => {
    const b = (e.target as HTMLElement).closest<HTMLButtonElement>('[data-v]');
    if (!b) return;
    view = b.dataset.v as typeof view;
    history.replaceState(null, '', view === 'semana' ? '#semana' : '#');
    draw();
    main.querySelector<HTMLElement>(`[data-v="${view}"]`)?.focus();
  });
  draw();
}
