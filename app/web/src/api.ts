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
  constructor(e: ApiError) {
    super(e.message);
    this.code = e.code;
    this.folios = e.folios ?? [];
  }
}

const UNEXPECTED: ApiError = { code: 'INTERNAL_ERROR', message: 'Ocurrió un error inesperado.' };
const OFFLINE: ApiError = { code: 'INTERNAL_ERROR', message: 'No se pudo conectar con el servidor.' };
const TIMEOUT: ApiError = { code: 'INTERNAL_ERROR', message: 'El servidor tardó demasiado en responder. Intente de nuevo.' };
const TIMEOUT_MS = 10_000;
export const LOGIN_PAGE = '/final/iniciar-sesion.html';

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
    throw new ApiClientError(controller.signal.aborted ? TIMEOUT : OFFLINE);
  } finally {
    clearTimeout(timer);
  }
  if (res.status === 204) return undefined as T; // sign-out and password changes answer with no body
  const data: unknown = await res.json().catch(() => undefined);
  if (!res.ok) {
    if (res.status === 401 && isApiError(data) && data.code === 'SESSION_INVALID') location.assign(LOGIN_PAGE);
    throw new ApiClientError(isApiError(data) ? data : UNEXPECTED);
  }
  if (data === undefined) throw new ApiClientError(UNEXPECTED);
  return data as T;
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
