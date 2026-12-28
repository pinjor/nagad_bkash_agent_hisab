import { useState } from 'react';
import { X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { api, ApiError } from '../foundations/sync';
import { RolePick } from './RolePick';
import { phoneDigits, phoneOk, pinDigits, type StaffRole } from './staff-shared';

/** নতুন কর্মচারী: name, phone, PIN and, for the owner, ভূমিকা (ADR-0022). */
export function StaffAdd({ online, owner, onAdded, onClose }: { online: boolean; owner: boolean; onAdded: () => Promise<void> | void; onClose: () => void }) {
  const [name, setName] = useState('');
  const [phone, setPhone] = useState('');
  const [pin, setPin] = useState('');
  const [role, setRole] = useState<StaffRole>('employee');
  const [error, setError] = useState('');
  async function add() {
    if (!name.trim()) { setError('নাম দিন'); return; }
    if (!phoneOk(phoneDigits(phone))) { setError('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'); return; }
    if (pin.length !== 4) { setError('৪ সংখ্যার পিন দিন'); return; }
    if (!online) { setError('কর্মচারী যোগ করতে ইন্টারনেট লাগবে'); return; }
    try {
      await api('/api/employees', { method: 'POST', body: JSON.stringify({ name: name.trim(), phone: phoneDigits(phone), pin, ...(owner ? { role } : {}) }) });
      onClose();
      await onAdded();
    } catch (cause) {
      setError(cause instanceof ApiError && cause.message === 'name_taken' ? 'এই নাম আছে' : cause instanceof ApiError && cause.message === 'phone_taken' ? 'এই ফোন আছে' : 'যোগ হয়নি');
    }
  }
  return <div className="modal-shade" onClick={onClose}><section className="wizard" role="dialog" aria-modal="true" aria-label="নতুন কর্মচারী" onClick={(event) => event.stopPropagation()}>
    <div className="wizard-header"><h2>নতুন কর্মচারী</h2><Button variant="ghost" size="touch" aria-label="বন্ধ করুন" onClick={onClose}><X /></Button></div>
    <div className="wizard-content staff-fields">
      <label><span>নাম<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label="কর্মচারীর নাম" placeholder="যেমন রহিম" value={name} maxLength={60} onChange={(event) => setName(event.target.value)} /></label>
      <label><span>ফোন<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label="কর্মচারীর ফোন" placeholder="যেমন ০১৭১১০০০০০০" inputMode="tel" maxLength={11} value={phone} onChange={(event) => setPhone(phoneDigits(event.target.value))} /></label>
      <label><span>৪ সংখ্যার পিন<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label="কর্মচারীর পিন" placeholder="যেমন ২২২২" inputMode="numeric" maxLength={4} value={pin} onChange={(event) => setPin(pinDigits(event.target.value))} /></label>
      {owner && <RolePick value={role} onChange={setRole} />}
      <Button variant="ledger" size="touch" onClick={add}>যোগ করুন</Button>
      {error && <p className="form-error" role="alert">{error}</p>}
    </div>
  </section></div>;
}
