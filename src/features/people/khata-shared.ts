import { currentLang, tx } from '@/i18n/current';
import { formatDate } from '@/i18n/formats';
export interface Person { id: string; name: string; phone: string; writer?: string; pending?: boolean }
export interface LoanEvent { id: string; type: string; amount_paisa: number; at: string; writer?: string }
export interface Loan { id: string; person_id: string; person_name: string; direction: 'lend' | 'borrow'; principal_paisa: number; remaining_paisa: number; pocket_id: string; opened_at: string; due_at?: string | null; closed_at: string | null; status: string; writer?: string; events: LoanEvent[]; pending?: boolean }
export interface PersonGroup { id: string; name: string; phone: string; writer: string; loans: Loan[] }

export function wrote(name?: string) {
  const clean = (name ?? '').trim();
  return clean || tx('khata.043');
}
export const stamp = (value: string) => formatDate(currentLang(), value, 'stamp');
export const statusText = (loan: Loan) => loan.pending ? tx('khata.044') : loan.status === 'closed' ? tx('khata.037') : loan.status === 'partial' ? tx('khata.036') : tx('khata.035');
/** A due date (`YYYY-MM-DD`) is kept as 18:00 Dhaka that day, as নতুন ধার does. */
export const dueStamp = (day: string) => (day ? Date.parse(`${day}T18:00:00+06:00`) : null);
export const dhakaDay = (iso?: string | null) => (iso ? new Date(iso).toLocaleDateString('en-CA', { timeZone: 'Asia/Dhaka' }) : '');
/** Pockets a loan can use: not ফার্মেসি or মোবাইল, and a borrow not ফ্লেক্সিলোড. */
export const loanPocket = (id: string, direction: 'lend' | 'borrow') => id !== 'PHARMA' && id !== 'MOBILE' && !(direction === 'borrow' && id === 'FLEXI');
export const repayments = (loan: Loan) => loan.events.filter((event) => event.type === 'repayment');
