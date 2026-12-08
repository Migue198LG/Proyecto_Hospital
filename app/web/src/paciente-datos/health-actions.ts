// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Actions of «Datos de salud»: the height and weight rows and the allergies (D-61; D-66). xd
import { allergyActions } from './allergy-actions.js';
import type { HealthActions } from './components/health.js';
import { measureActions } from './measure-actions.js';
import type { Ctx } from './run.js';

export const healthActions = (ctx: Ctx): HealthActions => ({ ...measureActions(ctx), ...allergyActions(ctx) });
