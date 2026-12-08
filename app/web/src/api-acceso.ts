// Owner: team api. Other teams change this file only through a reviewed PR. xd
// Sign-in, session, sign-out, self-registration and the own password; fetch stays in api.ts. xd
import type {
  ChangePasswordRequest,
  LoginRequest,
  PublicCaptureLine,
  PublicPaymentResponse,
  RegisterPatientRequest,
  RegisterPatientResponse,
  SessionInfo,
} from '../../shared/contract.js';
import { enc, patch, post, postKey, request } from './api.js';

export const accessApi = {
  login: (body: LoginRequest) => post<SessionInfo>('/api/auth/login', body),
  session: () => request<SessionInfo>('/api/auth/session'),
  logout: () => post<undefined>('/api/auth/logout', {}),
  register: (body: RegisterPatientRequest) => post<RegisterPatientResponse>('/api/auth/register', body),
  // Own password: the patient at /api/me, staff at /api/staff/me (D-64; D-150) xd
  // D-139 (041): the public capture-line page, without a session xd
  publicLine: (folio: string, reference: string) => request<PublicCaptureLine>(`/api/public/capture-line?folio=${enc(folio)}&reference=${enc(reference)}`),
  payPublicLine: (folio: string, reference: string, key: string) => postKey<PublicPaymentResponse>('/api/public/capture-line/payment', { folio, reference }, key),
  changePassword: (staff: boolean, body: ChangePasswordRequest) => patch<undefined>(staff ? '/api/staff/me/password' : '/api/me/password', body),
};
