import { Button } from '@/components/ui/button';
import type { StaffRole } from './staff-shared';

/** ভূমিকা: কর্মচারী or অ্যাডমিন (ADR-0022). Shown to the owner only. */
export function RolePick({ value, onChange }: { value: StaffRole; onChange: (role: StaffRole) => void }) {
  const pick = (role: StaffRole, label: string) => <Button type="button" variant={value === role ? 'ledger' : 'ghost'} size="touch" aria-pressed={value === role} onClick={() => onChange(role)}>{label}</Button>;
  return <div className="staff-role"><span>ভূমিকা</span><div className="segmented">{pick('employee', 'কর্মচারী')}{pick('admin', 'অ্যাডমিন')}</div></div>;
}

/** The অ্যাডমিন tag on a staff card and page. */
export const AdminTag = () => <span className="role-tag">অ্যাডমিন</span>;
