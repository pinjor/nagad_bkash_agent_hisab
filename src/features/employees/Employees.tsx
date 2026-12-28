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

function StaffCard({ item, digits, onOpen }: { item: StaffMember; digits: 'bn' | 'en' | undefined; onOpen: () => void }) {
  return <button className={`staff-card${isOn(item) ? '' : ' is-off'}`} onClick={onOpen}>
    <header><strong>{item.name}</strong>{isAdminRow(item) && <AdminTag />}<span>{item.phone || 'ফোন নেই'} · যোগ {when(item.created_at)}</span></header>
    <div className="stat-grid">
      <div><span>হিসাব</span><b>{number(item.txn_count, digits)}টি</b></div>
      <div><span>ঢুকিয়েছে</span><b>{taka(item.cash_in_paisa, digits)}</b></div>
      <div><span>বের করেছে</span><b>{taka(item.cash_out_paisa, digits)}</b></div>
      <div><span>ধার</span><b>{number(item.lend_count + item.borrow_count, digits)}টি</b></div>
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
  const load = () => api<StaffMember[]>('/api/employees?all=1').then(setStaffList).catch(() => setError('তালিকা আসেনি'));
  useEffect(() => {
    if (role !== 'admin' || !online) return;
    void load();
    api<{ owner?: boolean }>('/api/me').then((me) => setOwner(me.owner === true)).catch(() => undefined);
  }, [role, online]);
  const open = staffList.find((item) => item.id === openId);
  usePageTitle(open?.name ?? '');
  usePageBack(role === 'admin' && Boolean(open), () => { setOpenId(''); setError(''); });
  if (role !== 'admin') return <p className="field-hint">শুধু মালিক দেখতে পারেন।</p>;
  if (open) return <StaffDetail key={open.id} member={open} digits={digits} online={online}
    onSaved={(next) => setStaffList((rows) => rows.map((row) => row.id === next.id ? next : row))} />;
  const on = staffList.filter(isOn);
  const off = staffList.filter((item) => !isOn(item));
  const openOne = (id: string) => { setOpenId(id); setError(''); };
  return <div className="report-page">
    {error && <p className="form-error" role="alert">{error}</p>}
    {adding && <StaffAdd online={online} owner={owner} onAdded={load} onClose={() => setAdding(false)} />}
    <section className="settings-group"><h2>সবাই</h2><p className="field-hint">{number(on.length, digits)} জন</p>
      {on.length === 0 && <p>এখনো কোনো কর্মচারী নেই।</p>}
      <div className="day-list">{on.map((item) => <StaffCard key={item.id} item={item} digits={digits} onOpen={() => openOne(item.id)} />)}</div>
    </section>
    {off.length > 0 && <section className="settings-group"><h2>বন্ধ আছে</h2><p className="field-hint">{number(off.length, digits)} জন · লগইন করতে পারবে না</p>
      <div className="day-list">{off.map((item) => <StaffCard key={item.id} item={item} digits={digits} onOpen={() => openOne(item.id)} />)}</div>
    </section>}
    <Button variant="ledger" size="touch" className="staff-fab" onClick={() => { setAdding(true); setError(''); }}><UserPlus />নতুন কর্মচারী</Button>
  </div>;
}
