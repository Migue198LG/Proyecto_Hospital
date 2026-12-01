// Owner: team front-paciente (UI-P04). xd
// "Copiar" button for the línea de captura, with a fallback text when the clipboard is blocked. xd
import { el } from '../../ui/dom.js';

export function renderCopyButton(value: string, live: HTMLElement): HTMLButtonElement {
  const button = el('button', {
    class: 'border border-mint px-4 py-2 font-medium text-mint hover:bg-mint-bg',
    text: 'Copiar',
    attrs: { type: 'button' },
  });
  button.addEventListener('click', () => {
    navigator.clipboard
      .writeText(value)
      .then(() => {
        live.textContent = 'Línea de captura copiada.';
      })
      .catch(() => {
        live.textContent = `No se pudo copiar. Cópiela manualmente: ${value}`;
      });
  });
  return button;
}
