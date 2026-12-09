// Owner: team front-acceso (UI-C00–UI-C06). Other teams change this file only through a reviewed PR.
// Clínica blanca classes the public pages need and ui/ does not have yet; full strings, never built with .replace(). xd
// The owner moves them to ui/ (same names) in one PR after the look pass and changes the imports. xd

/** The row of a form's actions: a 2 px line above, 28 px of space, actions 28 px apart (.actions). xd */
export const ACTION_BAR = 'flex flex-wrap items-center gap-x-7 gap-y-3 border-t-2 border-line pt-7';

/** The text a «Leer más» or «¿Olvidó…?» disclosure opens: a 70-character column close under its summary (.more > div). xd */
export const MORE_BODY = 'flex max-w-[70ch] flex-col gap-1.5 pb-1.5 leading-[1.45]';

/** The help under a numbered question, indented so it starts under the title (.sec .help). xd */
export const SECTION_HELP_INDENT = '-mt-2 max-w-[calc(70ch+40px)] pl-10 text-sm text-ink-soft';
