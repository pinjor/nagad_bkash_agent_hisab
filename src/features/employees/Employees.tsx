import { useEffect, useState } from 'react';
import { UserPlus, X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { number, taka } from '../foundations/money';
import { api, ApiError } from '../foundations/sync';
import { useHisab } from '../foundations/Provider';
import { usePageBack, usePageTitle } from '../foundations/Shell';
import { StaffDetail } from './StaffDetail';
import { isOn, phoneDigits, phoneOk, pinDigits, when, type StaffMember } from './staff-shared';

function StaffCard({ item, digits, onOpen }: { item: StaffMember; digits: 'bn' | 'en' | undefined; onOpen: () => void }) {
  return <button className={`staff-card${isOn(item) ? '' : ' is-off'}`} onClick={onOpen}>
    <header><strong>{item.name}</strong><span>{item.phone || 'ফোন নেই'} · যোগ {when(item.created_at)}</span></header>
    <div className="stat-grid">
      <div><span>হিসাব</span><b>{number(item.txn_count, digits)}টি</b></div>
      <div><span>ঢুকিয়েছে</span><b>{taka(item.cash_in_paisa, digits)}</b></div>
      <div><span>বের করেছে</span><b>{taka(item.cash_out_paisa, digits)}</b></div>
      <div><span>ধার</span><b>{number(item.lend_count + item.borrow_count, digits)}টি</b></div>
    </div>
  </button>;
}

/** কর্মচারী: owner only. Staff list (switched-off ones under বন্ধ আছে), নতুন কর্মচারী, one member's page. */
export function EmployeesPage() {
  const { settings, role, online } = useHisab();
  const [adding, setAdding] = useState(false);
  const [staff, setStaff] = useState('');
  const [staffPhone, setStaffPhone] = useState('');
  const [staffPin, setStaffPin] = useState('');
  const [staffList, setStaffList] = useState<StaffMember[]>([]);
  const [openId, setOpenId] = useState('');
  const [error, setError] = useState('');
  const digits = settings?.digits;
  const load = () => api<StaffMember[]>('/api/employees?all=1').then(setStaffList).catch(() => setError('তালিকা আসেনি'));
  useEffect(() => { if (role === 'admin' && online) void load(); }, [role, online]);
  async function addStaff() {
    if (role !== 'admin') return;
    if (!staff.trim()) { setError('নাম দিন'); return; }
    if (!phoneOk(phoneDigits(staffPhone))) { setError('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'); return; }
    if (staffPin.length !== 4) { setError('৪ সংখ্যার পিন দিন'); return; }
    if (!online) { setError('কর্মচারী যোগ করতে ইন্টারনেট লাগবে'); return; }
    try {
      await api('/api/employees', { method: 'POST', body: JSON.stringify({ name: staff.trim(), phone: phoneDigits(staffPhone), pin: staffPin }) });
      setStaff(''); setStaffPhone(''); setStaffPin(''); setError(''); setAdding(false);
      await load();
    } catch (cause) {
      const message = cause instanceof ApiError && cause.message === 'name_taken' ? 'এই নাম আছে' : cause instanceof ApiError && cause.message === 'phone_taken' ? 'এই ফোন আছে' : 'যোগ হয়নি';
      setError(message);
    }
  }
  const open = staffList.find((item) => item.id === openId);
  usePageTitle(open?.name ?? '');
  usePageBack(role === 'admin' && Boolean(open), () => { setOpenId(''); setError(''); });
  if (role !== 'admin') return <p className="field-hint">শুধু মালিক দেখতে পারেন।</p>;
  if (open) return <StaffDetail key={open.id} member={open} digits={digits} online={online}
    onSaved={(next) => setStaffList((rows) => rows.map((row) => row.id === next.id ? next : row))} />;
  const on = staffList.filter(isOn);
  const off = staffList.filter((item) => !isOn(item));
  const openOne = (id: string) => { setOpenId(id); setError(''); };
  const close = () => { setAdding(false); setError(''); };
  return <div className="report-page">
    {!adding && error && <p className="form-error" role="alert">{error}</p>}
    {adding && <div className="modal-shade" onClick={close}><section className="wizard" role="dialog" aria-modal="true" aria-label="নতুন কর্মচারী" onClick={(event) => event.stopPropagation()}><div className="wizard-header"><h2>নতুন কর্মচারী</h2><Button variant="ghost" size="touch" aria-label="বন্ধ করুন" onClick={close}><X /></Button></div><div className="wizard-content staff-fields"><label><span>নাম<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label="কর্মচারীর নাম" placeholder="যেমন রহিম" value={staff} maxLength={60} onChange={(event) => setStaff(event.target.value)} /></label><label><span>ফোন<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label="কর্মচারীর ফোন" placeholder="যেমন ০১৭১১০০০০০০" inputMode="tel" maxLength={11} value={staffPhone} onChange={(event) => setStaffPhone(phoneDigits(event.target.value))} /></label><label><span>৪ সংখ্যার পিন<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label="কর্মচারীর পিন" placeholder="যেমন ২২২২" inputMode="numeric" maxLength={4} value={staffPin} onChange={(event) => setStaffPin(pinDigits(event.target.value))} /></label><Button variant="ledger" size="touch" onClick={addStaff}>যোগ করুন</Button>{error && <p className="form-error" role="alert">{error}</p>}</div></section></div>}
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
