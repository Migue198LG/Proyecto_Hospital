// Owner: team api. Other teams change this file only through a reviewed PR. xd
// Cashier calls: medication sales and the collection of service purchases registered by reception (D-56; D-83). xd
import type {
  CashierBuyer,
  CashierMedication,
  CashierPrescription,
  CashierReceipt,
  CashierReceiptDetail,
  CashierReceiptServiceLine,
  CashierSaleRequest,
  CashierSaleResponse,
  CashierServiceLine,
  CashierServicePurchase,
  CashierServiceSaleRequest,
  CashierServiceSaleResponse,
} from '../../shared/contract.js';
import { enc, post, request } from './api.js';

export const cashierApi = {
  cashierBuyers: (q: string) => request<CashierBuyer[]>(`/api/staff/cashier/buyers?q=${enc(q)}`),
  cashierPrescription: (folio: string) => request<CashierPrescription>(`/api/staff/cashier/prescriptions/${enc(folio)}`),
  cashierMedications: () => request<CashierMedication[]>('/api/staff/cashier/medications'),
  cashierServicePurchases: () => request<CashierServicePurchase[]>('/api/staff/cashier/service-purchases'),
  cashierServiceLines: (buyer: { patientId: number } | { walkInCustomerId: number }) => request<CashierServiceLine[]>('patientId' in buyer
    ? `/api/staff/cashier/service-lines?patientId=${enc(buyer.patientId)}` : `/api/staff/cashier/service-lines?walkInCustomerId=${enc(buyer.walkInCustomerId)}`),
  cashierSale: (body: CashierSaleRequest) => post<CashierSaleResponse>('/api/staff/cashier/sales', body),
  cashierServiceSale: (body: CashierServiceSaleRequest) => post<CashierServiceSaleResponse>('/api/staff/cashier/service-sales', body),
  cashierReceipts: () => request<CashierReceipt[]>('/api/staff/cashier/receipts'),
  cashierReceipt: (folio: string) => request<CashierReceiptDetail>(`/api/staff/cashier/receipts/${enc(folio)}`),
  cashierReceiptServices: (folio: string) => request<CashierReceiptServiceLine[]>(`/api/staff/cashier/receipts/${enc(folio)}/service-lines`),
};
