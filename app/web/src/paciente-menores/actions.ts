// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// What the buttons do: validate and link a minor, confirm and unlink one, then redraw the frame (D-67; D-133). xd
import type { LinkMinorRequest, LinkMinorResponse, MinorItem } from '../../../shared/contract.js';
import { api, isLost } from '../api.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { UNKNOWN_RESULT } from '../paciente-comun/reason-dialog.js';
import { STATUS } from '../paciente-comun/records.js';
import { errorText, focusFirstError } from '../ui/controls.js';
import type { ModalDialog } from '../ui/dialog.js';
import { hospitalDay } from '../ui/format.js';
import { openUnlinkDialog } from './components/unlink-dialog.js';
import { errorCode, linkProblem } from './errors.js';
import { EMPTY_FORM, fullName, state, toGender, type FormKey } from './state.js';
import type { ViewActions } from './view.js';

export interface Ui {
  main: HTMLElement;
  live: HTMLElement;
}

const CURP = /^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$/;
const focus = (id: string): void => document.getElementById(id)?.focus();

// The pending appointments of each minor; the earliest is the «Próxima cita». xd
export async function readMinors(): Promise<void> {
  state.minors = await api.minors();
  const rows = await Promise.all(state.minors.map((m) => api.patientAppointments(m.patientId).catch(() => [])));
  state.next = {};
  state.minors.forEach((m, i) => {
    const open = (rows[i] ?? []).filter((x) => x.status === STATUS[1] || x.status === STATUS[2]);
    state.next[m.patientId] = open.sort((x, y) => x.startAt.localeCompare(y.startAt))[0];
  });
}

function validate(): boolean {
  const f = state.form;
  const e: typeof state.errors = {};
  if (!CURP.test(f.curp.trim())) e.curp = 'Escriba la CURP completa de 18 caracteres, por ejemplo HEOM180622HDFRRT06.';
  if (!f.names.trim()) e.names = 'Escriba el nombre o los nombres del menor.';
  if (!f.lastName1.trim()) e.lastName1 = 'Escriba el primer apellido del menor.';
  if (!f.birthDate) e.birthDate = 'Escriba la fecha de nacimiento.';
  else if (f.birthDate > hospitalDay()) e.birthDate = 'La fecha de nacimiento no puede ser posterior a hoy.';
  if (!toGender(f.gender)) e.gender = 'Elija el género.';
  if (!f.relationship) e.relationship = 'Elija el parentesco.';
  state.errors = e;
  return Object.keys(e).length === 0;
}

export function createActions(ui: Ui, update: () => void, load: () => void): ViewActions {
  const say = (text: string): void => { ui.live.textContent = text; };

  // Reads the list again, then draws the frame again so the header's «Mis menores» link follows the session; it never throws. xd
  async function refresh(): Promise<void> {
    try {
      await readMinors();
    } catch (error: unknown) {
      state.listError = `No se pudo actualizar la lista de sus menores. ${errorText(error)}`;
    }
    const next = await mountPatientFrame('menores');
    if (next) { ui.main = next.main; ui.live = next.live; }
    state.sending = false;
  }

  async function submit(): Promise<void> {
    if (state.sending) return;
    state.formError = '';
    if (!validate()) { update(); focusFirstError(ui.main); return; }
    const f = state.form;
    const gender = toGender(f.gender);
    if (!gender) return;
    const body: LinkMinorRequest = {
      curp: f.curp.trim(), names: f.names.trim(), lastName1: f.lastName1.trim(), lastName2: f.lastName2.trim() || null,
      birthDate: f.birthDate, gender, relationship: f.relationship,
    };
    state.sending = true;
    update();
    let r: LinkMinorResponse;
    try {
      r = await api.linkMinor(body);
    } catch (error: unknown) {
      state.sending = false;
      const p = linkProblem(errorCode(error), errorText(error));
      if (p.field) state.errors[p.field] = p.text; else state.formError = p.text;
      update();
      say(p.text);
      if (p.field) focusFirstError(ui.main); else focus('add-error');
      return;
    }
    const name = fullName(r);
    state.addOk = r.created ? `Se vinculó a ${name} a su cuenta.` : `${name} volvió a quedar vinculado a su cuenta, con su expediente e historial.`;
    Object.assign(state, { addOpen: false, doneName: '', listError: '', form: { ...EMPTY_FORM } });
    await refresh();
    update();
    say(state.addOk);
    focus('list-title');
  }

  function unlinked(m: MinorItem): void {
    state.doneName = fullName(m);
    update();
    say(`Se desvinculó a ${fullName(m)} de su cuenta. Su expediente y su historial médico se conservan.`);
    focus(state.listError ? 'list-error' : 'done');
  }

  async function unlink(m: MinorItem, dialog: ModalDialog): Promise<void> {
    if (state.sending) return;
    state.sending = true;
    Object.assign(state, { doneName: '', listError: '' });
    dialog.setError('');
    dialog.setBusy('Desvinculando…');
    update();
    try {
      await api.unlinkMinor(m.patientId);
    } catch (error: unknown) {
      // Someone already ended this link (another tab), or no answer came (D-145): the list is read again before telling the result. xd
      const lost = isLost(error);
      const reread = lost ? await readMinors().then(() => true, () => false) : errorCode(error) === 'MINOR_NOT_LINKED';
      if (!reread) {
        // Without connection refresh() would leave the page: the dialog stays and shows the failure, or that the result is unknown. xd
        state.sending = false;
        dialog.setBusy();
        dialog.setError(lost ? UNKNOWN_RESULT : errorText(error));
        return update();
      }
      await refresh();
      dialog.close();
      if (lost && !state.listError && !state.minors.some((x) => x.patientId === m.patientId)) return unlinked(m);
      state.listError = state.listError || errorText(error);
      update();
      say(state.listError);
      return focus('list-error');
    }
    dialog.close();
    state.listError = '';
    await refresh();
    unlinked(m);
  }

  return {
    onAskUnlink(m) { openUnlinkDialog(m, (dialog) => void unlink(m, dialog)); },
    onOpen() { Object.assign(state, { addOpen: true, addOk: '' }); update(); focus('add-curp'); },
    onClose() { Object.assign(state, { addOpen: false, errors: {}, formError: '' }); update(); focus('add-open'); },
    onField(key: FormKey, value: string) {
      state.form[key] = value;
      if (state.errors[key]) { delete state.errors[key]; update(); }
    },
    onSubmit: () => void submit(),
    onRetry: load,
  };
}
