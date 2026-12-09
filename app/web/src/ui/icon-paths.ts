// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Icon geometry copied from the Claude Design canvases; colors come from currentColor. xd
import type { IconDef } from './icon-types.js';

export const PATHS_A: Record<string, IconDef> = {
  'alert': { vb: 24, sw: '2', join: false, shapes: [['circle', {cx: '12', cy: '12', r: '9'}], ['path', {d: 'M12 7.5v5.5M12 16.5v.01'}]] },
  'info': { vb: 24, sw: '2', join: false, shapes: [['circle', {cx: '12', cy: '12', r: '9'}], ['path', {d: 'M12 11v5.5M12 7.5v.01'}]] },
  'mail': { vb: 24, sw: '2', join: true, shapes: [['rect', {x: '3', y: '5', width: '18', height: '14', rx: '2'}], ['path', {d: 'M3 7l9 6 9-6'}]] },
  'id-card': { vb: 24, sw: '2', join: true, shapes: [['rect', {x: '4', y: '3', width: '16', height: '18', rx: '2'}], ['circle', {cx: '12', cy: '10', r: '3'}], ['path', {d: 'M8 17c1-2 2.4-3 4-3s3 1 4 3'}]] },
  'lock': { vb: 24, sw: '2', join: true, shapes: [['rect', {x: '5', y: '10.5', width: '14', height: '10', rx: '2'}], ['path', {d: 'M8 10.5V7.5a4 4 0 0 1 8 0v3'}]] },
  'eye': { vb: 24, sw: '2', join: true, shapes: [['path', {d: 'M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7S2 12 2 12z'}], ['circle', {cx: '12', cy: '12', r: '3'}]] },
  'eye-off': { vb: 24, sw: '2', join: true, shapes: [['path', {d: 'M3 3l18 18'}], ['path', {d: 'M10.6 5.1A10.4 10.4 0 0 1 12 5c6.4 0 10 7 10 7a17 17 0 0 1-3.2 4.1M6.6 6.6A17.5 17.5 0 0 0 2 12s3.6 7 10 7a9.7 9.7 0 0 0 5.4-1.6'}], ['path', {d: 'M9.9 9.9a3 3 0 0 0 4.2 4.2'}]] },
  'warning': { vb: 24, sw: '2.2', join: true, shapes: [['path', {d: 'M12 3.5 2.5 20h19L12 3.5z'}], ['path', {d: 'M12 10v4.5M12 17.5v.01'}]] },
  'check': { vb: 24, sw: '2.5', join: true, shapes: [['path', {d: 'M5 12.5l4.5 4.5L19 7.5'}]] },
  'chevron-down': { vb: 12, sw: '2', join: true, shapes: [['path', {d: 'M2 4l4 4 4-4'}]] },
  'plus': { vb: 24, sw: '2.5', join: false, shapes: [['path', {d: 'M12 5v14M5 12h14'}]] },
  'minus': { vb: 24, sw: '2.5', join: false, shapes: [['path', {d: 'M5 12h14'}]] },
  'search': { vb: 24, sw: '1.8', join: true, shapes: [['circle', {cx: '11', cy: '11', r: '6.5'}], ['path', {d: 'm16 16 4.5 4.5'}]] },
};
