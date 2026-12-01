// Owner: team front-base (Inicio). Other teams change this file only through a reviewed PR. xd
import '../style.css';
import { api } from '../api.js';
import { renderHeader } from '../ui/layout.js';

renderHeader();

const statusEl = document.querySelector<HTMLParagraphElement>('#status')!;

api
  .health()
  .then((h) => {
    statusEl.textContent = h.ok ? `Servidor conectado (base de datos: ${h.db})` : 'Servidor sin conexión a la base de datos';
  })
  .catch(() => {
    statusEl.textContent = 'No se pudo conectar con el servidor';
  });
