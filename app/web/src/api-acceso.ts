// Owner: team api. Other teams change this file only through a reviewed PR. xd
// Sign-in, session, sign-out, self-registration and the own password; fetch stays in api.ts. xd
import type {
  ChangePasswordRequest,
  LoginRequest,
  PublicPaymentLookupRequest,
  PublicPaymentPayRequest,
  PublicPaymentResult,
  PublicPaymentStatus,
  RegisterPatientRequest,
  RegisterPatientResponse,
  SessionInfo,
} from '../../shared/contract.js';
import { patch, post, postKey, request } from './api.js';

export const accessApi = {
  login: (body: LoginRequest) => post<SessionInfo>('/api/auth/login', body),
  session: () => request<SessionInfo>('/api/auth/session'),
  logout: () => post<undefined>('/api/auth/logout', {}),
  register: (body: RegisterPatientRequest) => post<RegisterPatientResponse>('/api/auth/register', body),
  // D-139: the public payment page, without a session; the folio and the reference travel in the body, never in the address xd
  lookupPublicPayment: (body: PublicPaymentLookupRequest) => post<PublicPaymentStatus>('/api/public/appointment-payment/lookup', body),
  payPublicPayment: (body: PublicPaymentPayRequest, key: string) => postKey<PublicPaymentResult>('/api/public/appointment-payment/pay', body, key),
  // Own password: the patient at /api/me, staff at /api/staff/me (D-64; D-150) xd
  changePassword: (staff: boolean, body: ChangePasswordRequest) => patch<undefined>(staff ? '/api/staff/me/password' : '/api/me/password', body),
};
