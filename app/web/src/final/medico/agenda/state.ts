// Owner: team front-medico (UI-D01). Other teams change this file only through a reviewed PR. xd
// The state of Agenda: the selected tab, kept in the address hash so a reload or a link returns to it. xd
export type AgendaTab = 'hoy' | 'esta' | 'siguiente';

export const TAB_LABELS: [AgendaTab, string][] = [
  ['hoy', 'Hoy'],
  ['esta', 'Esta semana'],
  ['siguiente', 'Semana siguiente'],
];

const HASH: Record<AgendaTab, string> = { hoy: '#hoy', esta: '#esta-semana', siguiente: '#semana-siguiente' };

export interface AgendaState {
  tab: AgendaTab;
}

function tabFromHash(hash: string): AgendaTab {
  const found = (Object.keys(HASH) as AgendaTab[]).find((tab) => HASH[tab] === hash);
  return found ?? 'hoy';
}

export const state: AgendaState = { tab: tabFromHash(location.hash) };

export function selectTab(tab: AgendaTab): void {
  state.tab = tab;
  history.replaceState(null, '', HASH[tab]);
}
