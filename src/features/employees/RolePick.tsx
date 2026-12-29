import { Button } from '@/components/ui/button';
import type { StaffRole } from './staff-shared';

import { tx } from '@/i18n/current';
/** ভূমিকা: কর্মচারী or অ্যাডমিন (ADR-0022). Shown to the owner only. */
export function RolePick({ value, onChange }: { value: StaffRole; onChange: (role: StaffRole) => void }) {
  const pick = (role: StaffRole, label: string) => <Button type="button" variant={value === role ? 'ledger' : 'ghost'} size="touch" aria-pressed={value === role} onClick={() => onChange(role)}>{label}</Button>;
  return <div className="staff-role"><span>{tx('staff.017')}</span><div className="segmented">{pick('employee', tx('shell.027'))}{pick('admin', tx('settings.093'))}</div></div>;
}

/** The অ্যাডমিন tag on a staff card and page. */
export const AdminTag = () => <span className="role-tag">{tx('settings.093')}</span>;
