import { useState } from 'react';
import { X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { api, ApiError } from '../foundations/sync';
import { RolePick } from './RolePick';
import { phoneDigits, phoneOk, pinDigits, type StaffRole } from './staff-shared';

import { tx } from '@/i18n/current';
/** নতুন কর্মচারী: name, phone, PIN and, for the owner, ভূমিকা (ADR-0022). */
export function StaffAdd({ online, owner, onAdded, onClose }: { online: boolean; owner: boolean; onAdded: () => Promise<void> | void; onClose: () => void }) {
  const [name, setName] = useState('');
  const [phone, setPhone] = useState('');
  const [pin, setPin] = useState('');
  const [role, setRole] = useState<StaffRole>('employee');
  const [error, setError] = useState('');
  async function add() {
    if (!name.trim()) { setError(tx('core.016')); return; }
    if (!phoneOk(phoneDigits(phone))) { setError(tx('core.015')); return; }
    if (pin.length !== 4) { setError(tx('staff.001')); return; }
    if (!online) { setError(tx('staff.002')); return; }
    try {
      await api('/api/employees', { method: 'POST', body: JSON.stringify({ name: name.trim(), phone: phoneDigits(phone), pin, ...(owner ? { role } : {}) }) });
      onClose();
      await onAdded();
    } catch (cause) {
      setError(cause instanceof ApiError && cause.message === 'name_taken' ? tx('settings.016') : cause instanceof ApiError && cause.message === 'phone_taken' ? tx('settings.018') : tx('staff.003'));
    }
  }
  return <div className="modal-shade" onClick={onClose}><section className="wizard" role="dialog" aria-modal="true" aria-label={tx('staff.004')} onClick={(event) => event.stopPropagation()}>
    <div className="wizard-header"><h2>{tx('staff.004')}</h2><Button variant="ghost" size="touch" aria-label={tx('core.028')} onClick={onClose}><X /></Button></div>
    <div className="wizard-content staff-fields">
      <label><span>{tx('shell.078')}<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label={tx('staff.051')} placeholder={tx('staff.005')} value={name} maxLength={60} onChange={(event) => setName(event.target.value)} /></label>
      <label><span>{tx('shell.007')}<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label={tx('staff.052')} placeholder={tx('shell.008')} inputMode="tel" maxLength={11} value={phone} onChange={(event) => setPhone(phoneDigits(event.target.value))} /></label>
      <label><span>{tx('shell.009')}<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label={tx('staff.053')} placeholder={tx('staff.007')} inputMode="numeric" maxLength={4} value={pin} onChange={(event) => setPin(pinDigits(event.target.value))} /></label>
      {owner && <RolePick value={role} onChange={setRole} />}
      <Button variant="ledger" size="touch" onClick={add}>{tx('staff.006')}</Button>
      {error && <p className="form-error" role="alert">{error}</p>}
    </div>
  </section></div>;
}
