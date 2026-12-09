// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Specialty illustrations of the access canvas, drawn at 30 px; colors come from currentColor. xd
import type { IconDef, IconName } from './icon-types.js';

export const PATHS_C: Partial<Record<IconName, IconDef>> = {
  'spec-general-medicine': { vb: 24, sw: '1.8', join: true, shapes: [['path', {d: 'M6 3v6a4 4 0 0 0 8 0V3'}], ['path', {d: 'M10 13v3a4 4 0 0 0 8 0v-2'}], ['circle', {cx: '18', cy: '12', r: '2'}]] },
  'spec-cardiology': { vb: 24, sw: '1.8', join: true, shapes: [['path', {d: 'M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z'}], ['path', {d: 'M7 12h3l1.5-2.5 2 5 1.5-2.5H17'}]] },
  'spec-dermatology': { vb: 24, sw: '1.8', join: true, shapes: [['circle', {cx: '12', cy: '12', r: '8'}], ['circle', {cx: '9', cy: '10', r: '1'}], ['circle', {cx: '14.5', cy: '13.5', r: '1.3'}], ['circle', {cx: '10.5', cy: '15', r: '.8'}]] },
  'spec-gynecology': { vb: 24, sw: '1.8', join: true, shapes: [['circle', {cx: '12', cy: '9', r: '5'}], ['path', {d: 'M12 14v7M9 18h6'}]] },
  'spec-nephrology': { vb: 24, sw: '1.8', join: true, shapes: [['path', {d: 'M9 4c-3 0-5 3-5 7s2 9 5 9 3-3 3-5-2-2-2-4 2-2 2-4-1-3-3-3z'}], ['path', {d: 'M15 4c3 0 5 3 5 7s-2 9-5 9'}]] },
  'spec-nutrition': { vb: 24, sw: '1.8', join: true, shapes: [['path', {d: 'M12 8c-4-2-8 1-7 6 1 4 4 7 7 6 3 1 6-2 7-6 1-5-3-8-7-6z'}], ['path', {d: 'M12 8c0-2 1-4 3-5'}]] },
  'spec-ophthalmology': { vb: 24, sw: '1.8', join: true, shapes: [['path', {d: 'M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z'}], ['circle', {cx: '12', cy: '12', r: '3'}]] },
  'spec-oncology': { vb: 24, sw: '1.8', join: true, shapes: [['path', {d: 'M12 3c-2 0-3 2-3 4 0 3 3 5 3 5s3-2 3-5c0-2-1-4-3-4z'}], ['path', {d: 'M12 12l-5 9M12 12l5 9'}]] },
  'spec-orthopedics': { vb: 24, sw: '1.8', join: true, shapes: [['path', {d: 'M8.5 6.5a2.5 2.5 0 1 0-3.5 3.5l9 9a2.5 2.5 0 1 0 3.5-3.5z'}], ['path', {d: 'M6.5 8.5L5 7M17.5 15.5L19 17'}]] },
  'spec-pediatrics': { vb: 24, sw: '1.8', join: true, shapes: [['circle', {cx: '12', cy: '6', r: '3'}], ['path', {d: 'M8 21v-6l-2-3 3-2h6l3 2-2 3v6'}]] },
};
