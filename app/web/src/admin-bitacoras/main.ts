// Owner: team front-admin (UI-A06). Other teams change this file only through a reviewed PR.
// Entry point of «Bitácoras»: reads the chosen log with its filters, one page at a time.
import '../style.css';
import { api, type LogFilter } from '../api.js';
import { mountFrame } from '../admin-comun/frame.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { checkFilters, PAGE_SIZE, state, type Loaded } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('bitacoras');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onKind: (kind) => { Object.assign(state, { kind, status: 'idle', loaded: undefined, errors: {} }); update(); },
    onSearch: () => { void read(1); },
    onPage: (page) => {
      // The list redraws while it loads; the focus goes back to the page button, or to the other one when this one is now disabled.
      const id = document.activeElement?.id ?? '';
      void read(page).then(() => {
        const same = document.getElementById(id);
        const other = document.getElementById(id === 'page-next' ? 'page-prev' : 'page-next');
        (same instanceof HTMLButtonElement && !same.disabled ? same : other)?.focus();
      });
    },
  }));

  async function fetchPage(f: LogFilter): Promise<Loaded> {
    switch (state.kind) {
      case 'status': return { kind: 'status', page: await api.appointmentStatusLog(f) };
      case 'history': return { kind: 'history', page: await api.consultationHistoryLog(f) };
      case 'catalog': return { kind: 'catalog', page: await api.catalogLog(f) };
    }
  }

  async function read(page: number): Promise<void> {
    if (!checkFilters()) { update(); focusFirstError(main); return; }
    const f: LogFilter = { page, pageSize: PAGE_SIZE, from: state.from || undefined, to: state.to || undefined };
    if (state.kind === 'catalog' && state.serviceId.trim()) f.serviceId = Number(state.serviceId);
    if (state.kind !== 'catalog' && state.folio.trim()) f.folio = state.folio.trim();
    state.status = 'loading';
    update();
    try {
      state.loaded = await fetchPage(f);
      state.status = 'ready';
      live.textContent = `${state.loaded.page.total} registro(s).`;
    } catch (error) {
      state.status = 'failed';
      state.error = errorText(error);
      live.textContent = state.error;
    }
    update();
  }

  update();
}
