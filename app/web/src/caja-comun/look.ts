// Owner: team front-caja (UI-K01–UI-K06). Other teams change this file only through a reviewed PR. xd
// Caja layout pieces the canvases draw and ui/ does not have yet: form-and-document columns, the side document and the wide filter field. xd

/** Two columns (canvas .cols): the form or list grows, the side document wraps under it on narrow screens. xd */
export const COLS = 'flex flex-wrap items-start gap-x-16 gap-y-8 print:block';
/** The wide column (canvas .form): grows from 620 px. xd */
export const COLS_MAIN = 'flex min-w-0 flex-[999_1_620px] flex-col';
/** The side document (canvas aside.doc): 300 px or more, at most 340 px and sticky from 1000 px; plain flow when printed. xd */
export const SIDE_DOC =
  'min-w-0 max-w-full flex-[1_1_300px] min-[1000px]:sticky min-[1000px]:top-[max(24px,calc(50vh-220px))] min-[1000px]:max-h-[calc(100vh-48px)] ' +
  'min-[1000px]:max-w-85 min-[1000px]:overflow-auto print:static print:max-h-none print:max-w-none print:overflow-visible';
/** The wide search field of a filter row (canvas .field.grow): 320 to 520 px. xd */
export const FILTER_FIELD_GROW = 'flex min-w-0 max-w-130 flex-[2_1_320px] flex-col gap-1.5';
