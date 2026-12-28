import { normalizeDigits, taka } from '../foundations/money';

export interface StaffActivity { at: string; kind: string; detail: string; amount_paisa: number; phone?: string }
export interface StaffMember {
  id: string; name: string; phone?: string; pin?: string; created_at: string; txn_count: number;
  cash_in_paisa: number; cash_out_paisa: number; flexi_paisa: number;
  lend_count: number; borrow_count: number; person_count: number;
  last_at: string | null; activity: StaffActivity[];
  /** false once the owner switched them off (ADR-0014). Older servers leave it out: on. */
  active?: boolean;
  /** ADR-0022. Older servers leave these out: an employee the caller may manage. */
  role?: StaffRole;
  can_manage?: boolean;
  can_set_role?: boolean;
}
export type StaffRole = 'admin' | 'employee';

export const isOn = (member: StaffMember) => member.active !== false;
export const isAdminRow = (member: StaffMember) => member.role === 'admin';
export const canManage = (member: StaffMember) => member.can_manage !== false;
export const phoneOk = (phone: string) => /^01\d{9}$/.test(phone);

export function pinDigits(value: string) {
  return normalizeDigits(value).replace(/\D/g, '').slice(0, 4);
}
export function phoneDigits(value: string) {
  return normalizeDigits(value).replace(/\D/g, '').slice(0, 11);
}
export function when(value: string) {
  return new Date(value).toLocaleString('bn-BD', { timeZone: 'Asia/Dhaka', day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' });
}
export function activityLine(row: StaffActivity, digits: 'bn' | 'en' | undefined) {
  const money = taka(row.amount_paisa, digits);
  const time = when(row.at);
  if (row.kind === 'person') return `নতুন মানুষ ${row.detail} · ${time}`;
  if (row.kind === 'loan') return `${row.detail === 'lend' ? 'ধার দিয়েছে' : 'ধার নিয়েছে'} ${money} · ${time}`;
  const names: Record<string, string> = { CASH_IN: 'টাকা ঢুকিয়েছে', CASH_OUT: 'টাকা বের করেছে', FLEXI: 'ফ্লেক্সি করেছে', LEND: 'ধার দিয়েছে', BORROW: 'ধার নিয়েছে', REPAY_IN: 'ফেরত পেয়েছে', REPAY_OUT: 'ফেরত দিয়েছে', OPENING: 'শুরুর হিসাব দিয়েছে' };
  return `${names[row.detail] ?? row.detail} ${money}${row.phone ? ` · ${row.phone}` : ''} · ${time}`;
}
