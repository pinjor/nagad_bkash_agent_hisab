import { useState } from 'react';
import { X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { api, ApiError } from '../foundations/sync';
import { RolePick } from './RolePick';
import { phoneDigits, phoneOk, pinDigits, type StaffMember, type StaffRole } from './staff-shared';

import { tx } from '@/i18n/current';
/** কর্মচারী এডিট (ADR-0014): name, phone, an optional new PIN and, for the owner, ভূমিকা (ADR-0022).
 *  Only changed fields are sent, in that order, stopping at the first refusal; each saved one reaches onSaved. */
export function StaffEdit({ member, online, onSaved, onClose }: {
  member: StaffMember; online: boolean; onSaved: (next: StaffMember) => void; onClose: (saved: boolean) => void;
}) {
  const [name, setName] = useState(member.name);
  const [phone, setPhone] = useState(member.phone ?? '');
  const [pin, setPin] = useState('');
  const [role, setRole] = useState<StaffRole>(member.role ?? 'employee');
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  async function save() {
    if (busy) return;
    const nextName = name.trim();
    if (!nextName) { setError(tx('core.016')); return; }
    if (!phoneOk(phone)) { setError(tx('core.015')); return; }
    if (pin && pin.length !== 4) { setError(tx('staff.001')); return; }
    if (!online) { setError(tx('core.009')); return; }
    setBusy(true);
    let now = member;
    const keep = (next: StaffMember) => { now = next; onSaved(next); };
    const post = <T,>(path: string, body: object) => api<T>(`/api/employees/${member.id}/${path}`, { method: 'POST', body: JSON.stringify(body) });
    try {
      if (nextName !== now.name) keep({ ...now, name: (await post<{ name: string }>('name', { name: nextName })).name });
      if (phone !== (now.phone ?? '')) keep({ ...now, phone: (await post<{ phone: string }>('phone', { phone })).phone });
      if (pin) keep({ ...now, pin: (await post<{ pin?: string }>('pin', { pin })).pin || pin });
      if (member.can_set_role && role !== (now.role ?? 'employee')) keep({ ...now, role: (await post<{ role: StaffRole }>('role', { role })).role });
      onClose(true);
    } catch (cause) {
      const code = cause instanceof ApiError ? cause.message : '';
      setError(code === 'name_taken' ? tx('settings.016') : code === 'phone_taken' ? tx('settings.018') : tx('khata.005'));
    } finally { setBusy(false); }
  }
  return <div className="modal-shade" onClick={() => onClose(false)}>
    <section className="wizard" role="dialog" aria-modal="true" aria-label={tx('staff.008')} onClick={(event) => event.stopPropagation()}>
      <div className="wizard-header"><h2>{tx('staff.008')}</h2><Button variant="ghost" size="touch" aria-label={tx('core.028')} onClick={() => onClose(false)}><X /></Button></div>
      <div className="wizard-content staff-fields">
        <label><span>{tx('shell.078')}</span><input className="text-input" aria-label={tx('staff.051')} placeholder={tx('staff.005')} value={name} maxLength={60} onChange={(event) => setName(event.target.value)} /></label>
        <label><span>{tx('shell.007')}</span><input className="text-input" aria-label={tx('staff.052')} placeholder={tx('shell.008')} inputMode="tel" maxLength={11} value={phone} onChange={(event) => setPhone(phoneDigits(event.target.value))} /></label>
        <label><span>{tx('staff.009')}</span><input className="text-input" aria-label={tx('staff.055')} placeholder={tx('staff.007')} inputMode="numeric" maxLength={4} value={pin} onChange={(event) => setPin(pinDigits(event.target.value))} /></label>
        <p className="field-hint">{tx('staff.010')}</p>
        {member.can_set_role && <RolePick value={role} onChange={setRole} />}
        <Button variant="ledger" size="touch" disabled={busy} onClick={save}>{tx('core.021')}</Button>
        {error && <p className="form-error" role="alert">{error}</p>}
      </div>
    </section>
  </div>;
}
