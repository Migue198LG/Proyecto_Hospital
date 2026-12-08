// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// State of «Mis datos»: the profile, every inline edit, the two account forms and the notice of each section. xd
import type { HealthProfile } from '../../../shared/contract.js';

export type Kind = 'height' | 'weight';
export type PasswordKey = 'current' | 'next' | 'repeat';
/** Which form started the write that is running. xd */
export type WriteKey = 'personal' | 'measure' | 'allergy' | 'remove' | 'mail' | 'pass';

/** The result of the last write of a section: shown as text, never only as a color. xd */
export interface Notice {
  ok: boolean;
  text: string;
}

export interface DatosState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  profile: HealthProfile | undefined;
  name: string;
  birth: string;
  email: string;
  busy: WriteKey | undefined;
  personal: { editing: 'phone' | 'gender' | undefined; phone: string; gender: string; error: string; notice: Notice | undefined };
  health: {
    measure: { kind: Kind; draft: string; error: string } | undefined;
    open: Record<Kind, boolean>;
    adding: boolean;
    allergy: string;
    allergyError: string;
    removing: { id: number; reason: string; error: string } | undefined;
    notice: Notice | undefined;
  };
  mail: { email: string; password: string; errors: { email?: string; password?: string }; notice: Notice | undefined };
  pass: { values: Record<PasswordKey, string>; errors: Partial<Record<PasswordKey, string>>; notice: Notice | undefined };
}

export const state: DatosState = {
  status: 'loading', error: '', profile: undefined, name: '', birth: '', email: '', busy: undefined,
  personal: { editing: undefined, phone: '', gender: '', error: '', notice: undefined },
  health: { measure: undefined, open: { height: false, weight: false }, adding: false, allergy: '', allergyError: '', removing: undefined, notice: undefined },
  mail: { email: '', password: '', errors: {}, notice: undefined },
  pass: { values: { current: '', next: '', repeat: '' }, errors: {}, notice: undefined },
};
