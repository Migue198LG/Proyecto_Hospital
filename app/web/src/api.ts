// Owner: team api. Other teams change this file only through a reviewed PR.
// The only place that calls fetch: every failure arrives as ApiClientError with the server's code and Spanish message.
// The endpoints live in api-<area>.ts and are composed here into one api object, so pages import only this file. xd
import type { ApiError } from '../../shared/contract.js';
import { accessApi } from './api-acceso.js';
import { adminApi } from './api-admin.js';
import { cashierApi } from './api-caja.js';
import { patientApi } from './api-paciente.js';
import { receptionApi } from './api-recepcion.js';

export type { LogFilter } from './api-admin.js';

export class ApiClientError extends Error implements ApiError {
  code: ApiError['code'];
  folios: string[];
  /** True when the answer never arrived or could not be read, so a write may or may not have been saved (D-145). */
  lost: boolean;
  /** The HTTP status of the answer, or undefined when none arrived. xd */
  status: number | undefined;
  constructor(e: ApiError, lost = false, status?: number) {
    super(e.message);
    this.code = e.code;
    this.folios = e.folios ?? [];
    this.lost = lost;
    this.status = status;
  }
}

/** D-145: the write's result is unknown; the page reloads before letting it be sent again. */
export const isLost = (error: unknown): boolean => error instanceof ApiClientError && error.lost;

/** D-145: a lost answer, a success that could not be read, a 5xx or a 409 means that the state shown may be old; a 400, 404, 422 or 429 wrote nothing. xd */
export const needsReread = (error: unknown): boolean => isLost(error) || (error instanceof ApiClientError && error.status !== undefined && (error.status < 400 || error.status === 409 || error.status >= 500));

const statusOf = (error: unknown): number | undefined => (error instanceof ApiClientError ? error.status : undefined);
/** D-145: the write may have been saved: no answer, a success that could not be read or a 5xx (a 409 is a clear rejection). xd */
export const isUnknownResult = (error: unknown): boolean => needsReread(error) && statusOf(error) !== 409;
/** The request was refused before anything was checked against the data, so what the page shows is still right. xd */
export const isBadInput = (error: unknown): boolean => [400, 429].includes(statusOf(error) ?? 0);

const UNEXPECTED: ApiError = { code: 'INTERNAL_ERROR', message: 'Ocurrió un error inesperado.' };
const OFFLINE: ApiError = { code: 'INTERNAL_ERROR', message: 'No se pudo conectar con el servidor.' };
const TIMEOUT: ApiError = { code: 'INTERNAL_ERROR', message: 'El servidor tardó demasiado en responder. Intente de nuevo.' };
const TIMEOUT_MS = 10_000;
export const LOGIN_PAGE = '/final/iniciar-sesion.html';
export const CHANGE_PASSWORD_PAGE = '/final/cambiar-contrasena.html';
export const NETWORK_PAGE = '/final/solo-red.html';
// The doctor's pages show the network failure in place: a failed autosave stays on screen and blocks closure (D-30; RN-45). xd
const DOCTOR_PAGES = '/final/medico/';

// D-150 and D-41: these answers mean the page itself cannot be used, so the browser goes to the page that explains it.
// The sign-in page shows the network error in place, and each destination page never redirects to itself.
function leaveFor(code: string): void {
  const here = location.pathname;
  if (code === 'PASSWORD_CHANGE_REQUIRED' && here !== CHANGE_PASSWORD_PAGE) location.assign(CHANGE_PASSWORD_PAGE);
  if (code === 'OUTSIDE_HOSPITAL_NETWORK' && here !== NETWORK_PAGE && here !== LOGIN_PAGE && !here.startsWith(DOCTOR_PAGES)) location.assign(NETWORK_PAGE);
}

function isApiError(data: unknown): data is ApiError {
  if (typeof data !== 'object' || data === null) return false;
  return typeof Reflect.get(data, 'code') === 'string' && typeof Reflect.get(data, 'message') === 'string';
}

// Reads time out after 10 s; a write never does, because it may already be committed when the network fails.
export async function request<T>(path: string, init: RequestInit = {}, canTimeOut = true): Promise<T> {
  const controller = new AbortController();
  const timer = canTimeOut ? setTimeout(() => controller.abort(), TIMEOUT_MS) : undefined;
  let res: Response;
  try {
    res = await fetch(path, { ...init, signal: controller.signal });
  } catch {
    throw new ApiClientError(controller.signal.aborted ? TIMEOUT : OFFLINE, true);
  } finally {
    clearTimeout(timer);
  }
  if (res.status === 204) return undefined as T; // sign-out and password changes answer with no body
  const data: unknown = await res.json().catch(() => undefined);
  if (!res.ok) {
    if (res.status === 401 && isApiError(data) && data.code === 'SESSION_INVALID') location.assign(LOGIN_PAGE);
    if (isApiError(data)) leaveFor(data.code);
    throw new ApiClientError(isApiError(data) ? data : UNEXPECTED, !isApiError(data) && res.status >= 500, res.status);
  }
  if (data === undefined) throw new ApiClientError(UNEXPECTED, false, res.status);
  return data as T;
}

// D-52: a PDF the server sends as an attachment; an error answer arrives as ApiClientError like any other call. xd
export async function download(path: string, fileName: string): Promise<void> {
  let res: Response;
  try {
    res = await fetch(path);
  } catch {
    throw new ApiClientError(OFFLINE);
  }
  if (!res.ok) {
    const data: unknown = await res.json().catch(() => undefined);
    throw new ApiClientError(isApiError(data) ? data : UNEXPECTED);
  }
  const url = URL.createObjectURL(await res.blob());
  const link = document.createElement('a');
  link.href = url;
  link.download = fileName;
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 10_000);
}

// Function declarations, not consts: the api-<area>.ts modules import them back while this module is still loading. xd
export function post<T>(path: string, body: unknown): Promise<T> {
  return request<T>(path, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }, false);
}

// Payments and purchases carry an Idempotency-Key header (UUID): a retry with the same key returns the stored result
export function postKey<T>(path: string, body: unknown, key: string): Promise<T> {
  return request<T>(path, { method: 'POST', headers: { 'Content-Type': 'application/json', 'Idempotency-Key': key }, body: JSON.stringify(body) }, false);
}

export function del<T>(path: string): Promise<T> {
  return request<T>(path, { method: 'DELETE' }, false);
}

export function patch<T>(path: string, body: unknown): Promise<T> {
  return request<T>(path, { method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }, false);
}

export function enc(value: number | string): string {
  return encodeURIComponent(String(value));
}

export const api = { ...accessApi, ...patientApi, ...receptionApi, ...cashierApi, ...adminApi };
