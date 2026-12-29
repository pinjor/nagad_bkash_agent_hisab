import { useState } from 'react';
import { Eye, EyeOff, Pencil, Smartphone, User, UserCheck, UserX } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { number, taka } from '../foundations/money';
import { api } from '../foundations/sync';
import { AdminTag } from './RolePick';
import { StaffEdit } from './StaffEdit';
import { activityLine, canManage, isAdminRow, isOn, when, type StaffMember } from './staff-shared';

import { tx } from '@/i18n/current';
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
    if (!online) { setError(active ? tx('staff.020') : tx('staff.021')); return; }
    try {
      await api(`/api/employees/${member.id}/active`, { method: 'POST', body: JSON.stringify({ active }) });
      setError('');
      onSaved({ ...member, active });
    } catch { setError(active ? tx('staff.022') : tx('staff.023')); }
  }
  return <div className="report-page">
    <p className="field-hint">{isAdminRow(member) && <AdminTag />}{tx('staff.025', { p: member.phone || tx('khata.007'), p2: when(member.created_at), last: member.last_at ? tx('staff.024', { p: when(member.last_at) }) : '' })}</p>
    {!on && <section className="staff-off" role="status"><strong>{tx('staff.015')}</strong><span>{tx('staff.038')}</span></section>}
    <section className="loan-card"><h2>{tx('reports.029')}</h2><div className="stat-grid">
      <div><span><i className="tone in" />{tx('staff.026')}</span><b>{taka(member.cash_in_paisa, digits)}</b></div>
      <div><span><i className="tone out" />{tx('staff.027')}</span><b>{taka(member.cash_out_paisa, digits)}</b></div>
      <div><span><i className="tone flexi" />{tx('staff.028')}</span><b>{taka(member.flexi_paisa, digits)}</b></div>
      <div><span><i className="tone loan" />{tx('staff.029')}</span><b>{tx('staff.030', { p: number(member.lend_count, digits) })}</b></div>
      <div><span><i className="tone loan" />{tx('staff.031')}</span><b>{tx('staff.030', { p: number(member.borrow_count, digits) })}</b></div>
      <div><span><i className="tone in" />{tx('staff.032')}</span><b>{tx('settings.089', { p: number(member.person_count, digits) })}</b></div>
      <div><span><i className="tone in" />{tx('staff.033')}</span><b>{tx('staff.030', { p: number(member.txn_count, digits) })}</b></div>
    </div></section>
    <section className="profile-card">
      <div className="profile-row"><User /><div><span>{tx('shell.078')}</span><strong>{member.name}</strong></div></div>
      <div className="profile-row"><Smartphone /><div><span>{tx('shell.007')}</span><strong>{member.phone || tx('khata.007')}</strong></div></div>
      <div className="profile-row"><Eye /><div><span>{tx('core.032')}</span><strong>{seePin ? (member.pin || tx('staff.034')) : '••••'}</strong></div><Button variant="outline" size="touch" aria-label={seePin ? tx('settings.022') : tx('settings.023')} onClick={() => setSeePin((shown) => !shown)}>{seePin ? <EyeOff /> : <Eye />}</Button></div>
      {saved && <p>{tx('home.020')}</p>}
    </section>
    {canManage(member) && <div className="staff-actions">
      {on ? <>
        <Button variant="outline" size="touch" onClick={() => { setError(''); setSaved(false); setEditing(true); }}><Pencil />{tx('khata.052')}</Button>
        <Button variant="outline" size="touch" className="staff-off-button" onClick={() => { setError(''); setAsking(true); }}><UserX />{tx('core.028')}</Button>
      </> : <Button variant="ledger" size="touch" onClick={() => setActive(true)}><UserCheck />{tx('staff.035')}</Button>}
    </div>}
    {error && <p className="form-error" role="alert">{error}</p>}
    <section className="settings-group"><h2>{tx('staff.036')}</h2>{member.activity.length === 0 ? <p>{tx('staff.037')}</p> : <ul className="timeline">{member.activity.map((row, index) => <li key={`${row.at}-${index}`}>{activityLine(row, digits)}</li>)}</ul>}</section>
    {editing && <StaffEdit member={member} online={online} onSaved={onSaved} onClose={(done) => { setEditing(false); if (done) setSeePin(false); setSaved(done); }} />}
    {asking && <div className="modal-shade" onClick={() => setAsking(false)}>
      <section className="wizard" role="alertdialog" aria-modal="true" aria-label={tx('staff.018', { name: member.name })} onClick={(event) => event.stopPropagation()}>
        <div className="wizard-content">
          <h2>{tx('staff.018', { name: member.name })}</h2>
          <p>{tx('staff.019')}</p>
          <div className="staff-actions">
            <Button variant="outline" size="touch" onClick={() => setAsking(false)}>{tx('shell.043')}</Button>
            <Button variant="destructive" size="touch" onClick={() => setActive(false)}>{tx('core.028')}</Button>
          </div>
        </div>
      </section>
    </div>}
  </div>;
}
