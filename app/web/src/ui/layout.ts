// Owner: team front-base. Other teams change this file only through a reviewed PR. xd

const LINKS = [
  { href: '/', label: 'Inicio' },
  { href: '/agendar.html', label: 'Agendar consulta' },
  { href: '/mis-citas.html', label: 'Mis citas' },
];

// Fills <header id="app-header"> with the common title and navigation xd
export function renderHeader(): void {
  const el = document.querySelector<HTMLElement>('#app-header');
  if (!el) return;
  el.className = 'border-b border-slate-200 px-6 py-4 flex flex-wrap items-center justify-between gap-3';
  const here = location.pathname === '/' ? '/' : location.pathname;
  const nav = LINKS.map(
    (l) => `<a href="${l.href}" class="text-sm ${l.href === here ? 'font-semibold text-slate-900' : 'text-slate-600 hover:text-slate-900'}">${l.label}</a>`,
  ).join('');
  el.innerHTML = `<a href="/" class="text-xl font-semibold">Hospital Callejas</a><nav class="flex gap-4">${nav}</nav>`;
}
