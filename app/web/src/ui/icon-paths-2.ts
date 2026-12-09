// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Icon geometry copied from the Claude Design canvases; colors come from currentColor. xd
import type { IconDef } from './icon-types.js';

export const PATHS_B: Record<string, IconDef> = {
  'check-circle': { vb: 24, sw: '2', join: true, shapes: [['circle', {cx: '12', cy: '12', r: '9'}], ['path', {d: 'm8 12.5 2.8 2.8L16.5 9.5'}]] },
  'clock': { vb: 24, sw: '1.8', join: true, shapes: [['circle', {cx: '12', cy: '12', r: '9'}], ['path', {d: 'M12 7v5l3 2'}]] },
  'ban': { vb: 24, sw: '1.8', join: true, shapes: [['circle', {cx: '12', cy: '12', r: '9'}], ['path', {d: 'm5.7 5.7 12.6 12.6'}]] },
  'file-text': { vb: 24, sw: '1.8', join: true, shapes: [['rect', {x: '5', y: '3.5', width: '14', height: '17', rx: '2'}], ['path', {d: 'M9 9h6M9 13h6M9 17h3'}]] },
  'calendar': { vb: 24, sw: '1.8', join: true, shapes: [['rect', {x: '3.5', y: '5', width: '17', height: '15', rx: '2'}], ['path', {d: 'M3.5 10h17M8 3v4M16 3v4'}]] },
  'alarm-clock': { vb: 24, sw: '2.2', join: true, shapes: [['circle', {cx: '12', cy: '13', r: '7.5'}], ['path', {d: 'M12 9.5V13l2.5 1.8M4.5 4.5 2.5 6.5M19.5 4.5l2 2'}]] },
  'map-pin': { vb: 24, sw: '2.2', join: true, shapes: [['path', {d: 'M12 21s-6.5-5.6-6.5-11a6.5 6.5 0 0 1 13 0c0 5.4-6.5 11-6.5 11z'}], ['circle', {cx: '12', cy: '10', r: '2.3'}]] },
  'edit': { vb: 24, sw: '2', join: true, shapes: [['path', {d: 'M4 20h4L19 9l-4-4L4 16v4z'}], ['path', {d: 'm14 6 4 4'}]] },
  'user': { vb: 24, sw: '2', join: false, shapes: [['circle', {cx: '12', cy: '8', r: '3.5'}], ['path', {d: 'M5 20c1-3.6 3.8-5.5 7-5.5s6 1.9 7 5.5'}]] },
  'spinner': { vb: 24, sw: '2.5', join: false, shapes: [['path', {d: 'M21 12a9 9 0 1 1-9-9'}]] },
  'credit-card': { vb: 24, sw: '1.8', join: true, shapes: [['rect', {x: '3.5', y: '6', width: '17', height: '12', rx: '2'}], ['path', {d: 'M3.5 10h17M7 14.5h4'}]] },
  'users': { vb: 24, sw: '1.8', join: true, shapes: [['circle', {cx: '9', cy: '8', r: '3'}], ['circle', {cx: '17', cy: '10', r: '2.2'}], ['path', {d: 'M3.5 19c.8-3 3-4.6 5.5-4.6s4.7 1.6 5.5 4.6M14.5 15.2c.8-.5 1.6-.7 2.5-.7 1.9 0 3.4 1.2 4 3.5'}]] },
};
