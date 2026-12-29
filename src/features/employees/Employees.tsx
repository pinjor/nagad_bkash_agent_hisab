import { useEffect, useState } from 'react';
import { UserPlus } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { number, taka } from '../foundations/money';
import { api } from '../foundations/sync';
import { useHisab } from '../foundations/Provider';
import { usePageBack, usePageTitle } from '../foundations/Shell';
import { AdminTag } from './RolePick';
import { StaffAdd } from './StaffAdd';
import { StaffDetail } from './StaffDetail';
import { isAdminRow, isOn, when, type StaffMember } from './staff-shared';

import { tx } from '@/i18n/current';
function StaffCard({ item, digits, onOpen }: { item: StaffMember; digits: 'bn' | 'en' | undefined; onOpen: () => void }) {
  return <button className={`staff-card${isOn(item) ? '' : ' is-off'}`} onClick={onOpen}>
    <header><strong>{item.name}</strong>{isAdminRow(item) && <AdminTag />}<span>{tx('staff.047', { p: item.phone || tx('khata.007'), p2: when(item.created_at) })}</span></header>
    <div className="stat-grid">
      <div><span>{tx('reports.029')}</span><b>{tx('staff.030', { p: number(item.txn_count, digits) })}</b></div>
      <div><span>{tx('staff.026')}</span><b>{taka(item.cash_in_paisa, digits)}</b></div>
      <div><span>{tx('staff.027')}</span><b>{taka(item.cash_out_paisa, digits)}</b></div>
      <div><span>{tx('home.010')}</span><b>{tx('staff.030', { p: number(item.lend_count + item.borrow_count, digits) })}</b></div>
    </div>
  </button>;
}

/** কর্মচারী: admins only. Staff list (switched-off ones under বন্ধ আছে), নতুন কর্মচারী, one member's page. */
export function EmployeesPage() {
  const { settings, role, online } = useHisab();
  const [adding, setAdding] = useState(false);
  const [owner, setOwner] = useState(false);
  const [staffList, setStaffList] = useState<StaffMember[]>([]);
  const [openId, setOpenId] = useState('');
  const [error, setError] = useState('');
  const digits = settings?.digits;
  const load = () => api<StaffMember[]>('/api/employees?all=1').then(setStaffList).catch(() => setError(tx('staff.011')));
  useEffect(() => {
    if (role !== 'admin' || !online) return;
    void load();
    api<{ owner?: boolean }>('/api/me').then((me) => setOwner(me.owner === true)).catch(() => undefined);
  }, [role, online]);
  const open = staffList.find((item) => item.id === openId);
  usePageTitle(open?.name ?? '');
  usePageBack(role === 'admin' && Boolean(open), () => { setOpenId(''); setError(''); });
  if (role !== 'admin') return <p className="field-hint">{tx('staff.012')}</p>;
  if (open) return <StaffDetail key={open.id} member={open} digits={digits} online={online}
    onSaved={(next) => setStaffList((rows) => rows.map((row) => row.id === next.id ? next : row))} />;
  const on = staffList.filter(isOn);
  const off = staffList.filter((item) => !isOn(item));
  const openOne = (id: string) => { setOpenId(id); setError(''); };
  return <div className="report-page">
    {error && <p className="form-error" role="alert">{error}</p>}
    {adding && <StaffAdd online={online} owner={owner} onAdded={load} onClose={() => setAdding(false)} />}
    <section className="settings-group"><h2>{tx('staff.013')}</h2><p className="field-hint">{tx('settings.089', { p: number(on.length, digits) })}</p>
      {on.length === 0 && <p>{tx('staff.014')}</p>}
      <div className="day-list">{on.map((item) => <StaffCard key={item.id} item={item} digits={digits} onOpen={() => openOne(item.id)} />)}</div>
    </section>
    {off.length > 0 && <section className="settings-group"><h2>{tx('staff.015')}</h2><p className="field-hint">{tx('staff.016', { p: number(off.length, digits) })}</p>
      <div className="day-list">{off.map((item) => <StaffCard key={item.id} item={item} digits={digits} onOpen={() => openOne(item.id)} />)}</div>
    </section>}
    <Button variant="ledger" size="touch" className="staff-fab" onClick={() => { setAdding(true); setError(''); }}><UserPlus />{tx('staff.004')}</Button>
  </div>;
}
