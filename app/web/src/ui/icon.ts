// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Builds inline SVG icons with createElementNS only; the geometry lives in icon-paths*.ts. xd
import { PATHS_A } from './icon-paths.js';
import { PATHS_B } from './icon-paths-2.js';
import { PATHS_C } from './icon-paths-3.js';
import type { IconDef, IconName } from './icon-types.js';

export type { IconName } from './icon-types.js';

export interface IconOptions {
  size?: 16 | 20 | 22 | 24 | 28 | 30 | 40;
  label?: string;
  class?: string;
}

const NS = 'http://www.w3.org/2000/svg';

function lookup(name: IconName): IconDef {
  const def = PATHS_A[name] ?? PATHS_B[name] ?? PATHS_C[name];
  if (def === undefined) throw new Error('Unknown icon: ' + name);
  return def;
}

export function icon(name: IconName, opts: IconOptions = {}): SVGSVGElement {
  const def = lookup(name);
  const size = String(opts.size ?? 20);
  const svg = document.createElementNS(NS, 'svg');
  const attrs: Record<string, string> = {
    viewBox: '0 0 ' + def.vb + ' ' + def.vb,
    width: size,
    height: size,
    fill: 'none',
    stroke: 'currentColor',
    'stroke-width': def.sw,
    'stroke-linecap': 'round',
    class: ['inline-block shrink-0', opts.class].filter(Boolean).join(' '),
  };
  if (def.join) attrs['stroke-linejoin'] = 'round';
  for (const [key, value] of Object.entries(attrs)) svg.setAttribute(key, value);
  if (opts.label === undefined) {
    svg.setAttribute('aria-hidden', 'true');
    svg.setAttribute('focusable', 'false');
  } else {
    svg.setAttribute('role', 'img');
    svg.setAttribute('aria-label', opts.label);
  }
  for (const [tag, shape] of def.shapes) {
    const node = document.createElementNS(NS, tag);
    for (const [key, value] of Object.entries(shape)) node.setAttribute(key, value);
    svg.append(node);
  }
  return svg;
}
