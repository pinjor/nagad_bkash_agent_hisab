import { normalizeDigits, taka } from '../foundations/money';

import { currentLang, tx } from '@/i18n/current';
import { formatDate } from '@/i18n/formats';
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
  return formatDate(currentLang(), value, 'stamp');
}
export function activityLine(row: StaffActivity, digits: 'bn' | 'en' | undefined) {
  const money = taka(row.amount_paisa, digits);
  const time = when(row.at);
  if (row.kind === 'person') return tx('staff.045', { detail: row.detail, time });
  if (row.kind === 'loan') return tx('staff.046', { p: row.detail === 'lend' ? tx('staff.029') : tx('staff.031'), money, time });
  const names: Record<string, string> = { CASH_IN: tx('staff.039'), CASH_OUT: tx('staff.040'), FLEXI: tx('staff.041'), LEND: tx('staff.029'), BORROW: tx('staff.031'), REPAY_IN: tx('staff.042'), REPAY_OUT: tx('staff.043'), OPENING: tx('staff.044') };
  return `${names[row.detail] ?? row.detail} ${money}${row.phone ? ` · ${row.phone}` : ''} · ${time}`;
}
