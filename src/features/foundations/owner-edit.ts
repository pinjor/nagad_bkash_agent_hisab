import { ApiError, api, countPending } from './sync';

/** Owner edit and বাতিল (ADR-0017): online only, and never while this device still has rows waiting. */
export const OFFLINE = 'বদলাতে ইন্টারনেট লাগবে';
export const WAITING = 'আগে এই ফোনের হিসাব পাঠানো হোক, তারপর আবার চেষ্টা করুন';
export const FAILED = 'বদলানো যায়নি';

/** '' when the owner may change things now; otherwise the reason to show. */
export async function ownerReady(state: { online: boolean; syncNow: () => Promise<void> }) {
  if (!state.online) return OFFLINE;
  await state.syncNow();
  return (await countPending()) > 0 ? WAITING : '';
}

const copy: Record<string, string> = {
  over_balance: 'মোট ব্যালেন্স শূন্যের নিচে যাবে',
  already_void: 'আগেই বাতিল হয়েছে',
  unlinked: 'এই ধারের টাকার হিসাব মেলেনি, বদলানো যাবে না',
  bad_amount: 'সঠিক টাকা লিখুন',
  bad_phone: 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে',
  bad_party: 'নাম দিন',
  bad_name: 'নাম দিন',
  bad_address: 'ঠিকানা ২০০ অক্ষরের মধ্যে লিখুন',
  bad_remarks: 'মন্তব্য ৩০০ অক্ষরের মধ্যে লিখুন',
  bad_opening: 'শুরুর হিসাব এখনো দেওয়া হয়নি',
};

/** The Bangla line for a failed owner change; `repaid` fills the below_repaid message. */
export function ownerError(error: unknown, repaid = '') {
  if (error instanceof ApiError) {
    if (error.message === 'below_repaid') return `ফেরত হয়েছে ${repaid}, এর কম করা যাবে না`;
    return copy[error.message] ?? FAILED;
  }
  return error instanceof TypeError ? OFFLINE : FAILED;
}

export interface EntryChange { amount_paisa: number; pocket_id: string; phone: string; party: string }
export interface EditRecord { action: 'edit' | 'void'; before: Record<string, unknown>; after: Record<string, unknown>; actor: string; at: string }

export const editEntry = (id: string, change: EntryChange) => api<EntryChange & { id: string }>(`/api/transactions/${id}/edit`, { method: 'POST', body: JSON.stringify(change) });
export const voidEntry = (id: string) => api<{ id: string }>(`/api/transactions/${id}/void`, { method: 'POST', body: '{}' });
export const editHistory = (entity: string, id: string) => api<EditRecord[]>(`/api/edits?${new URLSearchParams({ entity, id })}`);

// খাতা (ADR-0018)
const post = <T,>(path: string, body: object = {}) => api<T>(path, { method: 'POST', body: JSON.stringify(body) });
export const editPerson = (id: string, change: { name: string; phone: string }) => post<{ id: string; name: string; phone: string }>(`/api/people/${id}/edit`, change);
export const deletePerson = (id: string) => post<{ id: string; loans: number; repayments: number }>(`/api/people/${id}/delete`);
export const editLoan = (id: string, change: { principal_paisa: number; pocket_id: string; due_at: number | null }) => post<{ id: string; status: string; remaining_paisa: number }>(`/api/loans/${id}/edit`, change);
export const voidLoan = (id: string) => post<{ id: string; repayments: number }>(`/api/loans/${id}/void`);
export const voidRepayment = (id: string) => post<{ id: string; loan_id: string }>(`/api/loan-events/${id}/void`);

// তথ্য and শুরুর হিসাব (ADR-0019)
export interface InfoChange { name: string; address: string; remarks: string }
export interface Opening { id: string | null; pockets: Record<string, number> }
export const editInfo = (txnId: string, change: InfoChange) => post<InfoChange & { txn_id: string; phone: string }>(`/api/info/${txnId}/edit`, change);
export const openingOf = () => api<Opening>('/api/opening');
export const editOpening = (pockets: Record<string, number>) => post<Opening & { amount_paisa: number }>('/api/opening/edit', { pockets });
