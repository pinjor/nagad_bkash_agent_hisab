import { useState } from 'react';
import { Eye, EyeOff, Pencil, Smartphone, User, UserCheck, UserX } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { number, taka } from '../foundations/money';
import { api } from '../foundations/sync';
import { AdminTag } from './RolePick';
import { StaffEdit } from './StaffEdit';
import { activityLine, canManage, isAdminRow, isOn, when, type StaffMember } from './staff-shared';

/** One staff member's page: totals, নাম/ফোন/পিন, এডিট, বন্ধ করুন / আবার চালু করুন (ADR-0014). */
export function StaffDetail({ member, digits, online, onSaved }: {
  member: StaffMember; digits: 'bn' | 'en' | undefined; online: boolean; onSaved: (next: StaffMember) => void;
}) {
  const [editing, setEditing] = useState(false);
  const [asking, setAsking] = useState(false);
  const [seePin, setSeePin] = useState(false);
  const [saved, setSaved] = useState(false);
  const [error, setError] = useState('');
  const on = isOn(member);
  async function setActive(active: boolean) {
    setAsking(false);
    setSaved(false);
    if (!online) { setError(active ? 'চালু করতে ইন্টারনেট লাগবে' : 'বন্ধ করতে ইন্টারনেট লাগবে'); return; }
    try {
      await api(`/api/employees/${member.id}/active`, { method: 'POST', body: JSON.stringify({ active }) });
      setError('');
      onSaved({ ...member, active });
    } catch { setError(active ? 'চালু হয়নি' : 'বন্ধ হয়নি'); }
  }
  return <div className="report-page">
    <p className="field-hint">{isAdminRow(member) && <AdminTag />}{member.phone || 'ফোন নেই'} · যোগ {when(member.created_at)}{member.last_at ? ` · শেষ কাজ ${when(member.last_at)}` : ''}</p>
    {!on && <section className="staff-off" role="status"><strong>বন্ধ আছে</strong><span>লগইন করতে পারবে না। আগের হিসাব থেকে গেছে।</span></section>}
    <section className="loan-card"><h2>হিসাব</h2><div className="stat-grid">
      <div><span><i className="tone in" />ঢুকিয়েছে</span><b>{taka(member.cash_in_paisa, digits)}</b></div>
      <div><span><i className="tone out" />বের করেছে</span><b>{taka(member.cash_out_paisa, digits)}</b></div>
      <div><span><i className="tone flexi" />ফ্লেক্সি</span><b>{taka(member.flexi_paisa, digits)}</b></div>
      <div><span><i className="tone loan" />ধার দিয়েছে</span><b>{number(member.lend_count, digits)}টি</b></div>
      <div><span><i className="tone loan" />ধার নিয়েছে</span><b>{number(member.borrow_count, digits)}টি</b></div>
      <div><span><i className="tone in" />মানুষ</span><b>{number(member.person_count, digits)} জন</b></div>
      <div><span><i className="tone in" />মোট হিসাব</span><b>{number(member.txn_count, digits)}টি</b></div>
    </div></section>
    <section className="profile-card">
      <div className="profile-row"><User /><div><span>নাম</span><strong>{member.name}</strong></div></div>
      <div className="profile-row"><Smartphone /><div><span>ফোন</span><strong>{member.phone || 'ফোন নেই'}</strong></div></div>
      <div className="profile-row"><Eye /><div><span>পিন</span><strong>{seePin ? (member.pin || 'এখনো সেভ নেই') : '••••'}</strong></div><Button variant="outline" size="touch" aria-label={seePin ? 'পিন লুকান' : 'পিন দেখুন'} onClick={() => setSeePin((shown) => !shown)}>{seePin ? <EyeOff /> : <Eye />}</Button></div>
      {saved && <p>সেভ হয়েছে</p>}
    </section>
    {canManage(member) && <div className="staff-actions">
      {on ? <>
        <Button variant="outline" size="touch" onClick={() => { setError(''); setSaved(false); setEditing(true); }}><Pencil />এডিট</Button>
        <Button variant="outline" size="touch" className="staff-off-button" onClick={() => { setError(''); setAsking(true); }}><UserX />বন্ধ করুন</Button>
      </> : <Button variant="ledger" size="touch" onClick={() => setActive(true)}><UserCheck />আবার চালু করুন</Button>}
    </div>}
    {error && <p className="form-error" role="alert">{error}</p>}
    <section className="settings-group"><h2>কাজ</h2>{member.activity.length === 0 ? <p>এখনো কোনো কাজ নেই</p> : <ul className="timeline">{member.activity.map((row, index) => <li key={`${row.at}-${index}`}>{activityLine(row, digits)}</li>)}</ul>}</section>
    {editing && <StaffEdit member={member} online={online} onSaved={onSaved} onClose={(done) => { setEditing(false); if (done) setSeePin(false); setSaved(done); }} />}
    {asking && <div className="modal-shade" onClick={() => setAsking(false)}>
      <section className="wizard" role="alertdialog" aria-modal="true" aria-label={`${member.name} কে বন্ধ করবেন?`} onClick={(event) => event.stopPropagation()}>
        <div className="wizard-content">
          <h2>{member.name} কে বন্ধ করবেন?</h2>
          <p>বন্ধ করলে আর লগইন করতে পারবে না। আগের হিসাব থেকে যাবে।</p>
          <div className="staff-actions">
            <Button variant="outline" size="touch" onClick={() => setAsking(false)}>থাক</Button>
            <Button variant="destructive" size="touch" onClick={() => setActive(false)}>বন্ধ করুন</Button>
          </div>
        </div>
      </section>
    </div>}
  </div>;
}
