import { useState, type ReactNode } from 'react';
import { X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { seedPockets } from '../foundations/db';
import { phoneDigits, phoneOk, taka, toPaisa } from '../foundations/money';
import { useHisab } from '../foundations/Provider';
import { PocketMark } from '../foundations/PocketMark';
import { editLoan, editPerson, ownerError, ownerReady } from '../foundations/owner-edit';
import { dhakaDay, dueStamp, loanPocket, type Loan, type PersonGroup } from './khata-shared';

function Sheet({ title, onClose, children }: { title: string; onClose: () => void; children: ReactNode }) {
  return <div className="modal-shade" onClick={(event) => { event.stopPropagation(); onClose(); }}>
    <section className="wizard" role="dialog" aria-modal="true" aria-label={title} onClick={(event) => event.stopPropagation()}>
      <div className="wizard-header"><h2>{title}</h2><Button variant="ghost" size="touch" aria-label="বন্ধ করুন" onClick={onClose}><X /></Button></div>
      <div className="wizard-content staff-fields">{children}</div>
    </section>
  </div>;
}

/** Runs one owner change: online, synced, empty outbox (ADR-0017), then [send]. Returns the error to show, or ''. */
function useOwnerSave() {
  const { online, syncNow } = useHisab();
  const [busy, setBusy] = useState(false);
  return { busy, save: async (send: () => Promise<unknown>, repaid = '') => {
    if (busy) return '';
    setBusy(true);
    try {
      const why = await ownerReady({ online, syncNow });
      if (why) return why;
      await send();
      return '';
    } catch (cause) { return ownerError(cause, repaid); } finally { setBusy(false); }
  } };
}

/** মানুষ এডিট (ADR-0018): name and phone (empty or BR-30). */
export function PersonEdit({ person, onSaved, onClose }: { person: PersonGroup; onSaved: () => void; onClose: () => void }) {
  const [name, setName] = useState(person.name);
  const [phone, setPhone] = useState(person.phone);
  const [error, setError] = useState('');
  const { busy, save } = useOwnerSave();
  async function submit() {
    setError('');
    const clean = name.trim();
    if (!clean) { setError('নাম দিন'); return; }
    if (phone && !phoneOk(phone)) { setError('ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে'); return; }
    const why = await save(() => editPerson(person.id, { name: clean, phone }));
    if (why) setError(why); else onSaved();
  }
  return <Sheet title="মানুষ এডিট" onClose={onClose}>
    <label><span>নাম</span><input className="text-input" aria-label="নাম" maxLength={80} value={name} onChange={(event) => setName(event.target.value)} /></label>
    <label><span>ফোন</span><input className="text-input" aria-label="ফোন" placeholder="ফোন নম্বর, ০১ দিয়ে ১১ সংখ্যা" inputMode="tel" maxLength={11} value={phone} onChange={(event) => setPhone(phoneDigits(event.target.value))} /></label>
    <Button variant="ledger" size="touch" disabled={busy} onClick={submit}>সেভ করুন</Button>
    {error && <p className="form-error" role="alert">{error}</p>}
  </Sheet>;
}

/** ধার এডিট (ADR-0018): amount (not below what was repaid), pocket and due date. */
export function LoanEdit({ loan, onSaved, onClose }: { loan: Loan; onSaved: () => void; onClose: () => void }) {
  const { settings } = useHisab();
  const [value, setValue] = useState(String(loan.principal_paisa / 100));
  const [pocket, setPocket] = useState(loan.pocket_id);
  const [due, setDue] = useState(dhakaDay(loan.due_at));
  const [error, setError] = useState('');
  const { busy, save } = useOwnerSave();
  const paid = loan.principal_paisa - loan.remaining_paisa;
  const repaid = taka(paid, settings?.digits);
  async function submit() {
    setError('');
    const amount = (() => { try { return toPaisa(value || '0'); } catch { return null; } })();
    if (amount == null) { setError('সঠিক টাকা লিখুন'); return; }
    if (!amount) { setError('টাকার পরিমাণ দিন'); return; }
    if (amount < paid) { setError(`ফেরত হয়েছে ${repaid}, এর কম করা যাবে না`); return; }
    const why = await save(() => editLoan(loan.id, { principal_paisa: amount, pocket_id: pocket, due_at: dueStamp(due) }), repaid);
    if (why) setError(why); else onSaved();
  }
  return <Sheet title="ধার এডিট" onClose={onClose}>
    <p className="field-hint">{loan.direction === 'lend' ? 'ধার দিয়েছি' : 'ধার নিয়েছি'}</p>
    <div className="pocket-circles entry-pockets" role="group" aria-label="কোন পকেট থেকে">
      {seedPockets.filter((one) => loanPocket(one.id, loan.direction)).map((one) => <button type="button" key={one.id} className={`pocket-circle ${one.color}${pocket === one.id ? ' on' : ''}`} aria-pressed={pocket === one.id} onClick={() => setPocket(one.id)}><span className="pocket-bubble"><PocketMark id={one.id} /></span><span className="pocket-name">{one.name_bn}</span></button>)}
    </div>
    <label><span>টাকার পরিমাণ</span><input className="text-input" aria-label="টাকার পরিমাণ" inputMode="decimal" value={value} onChange={(event) => setValue(event.target.value)} /></label>
    {paid > 0 && <p className="field-hint">ফেরত হয়েছে {repaid}</p>}
    <label><span>কবে ফেরত আশা</span><input className="text-input" type="date" aria-label="কবে ফেরত আশা" value={due} onChange={(event) => setDue(event.target.value)} /></label>
    <Button variant="ledger" size="touch" disabled={busy} onClick={submit}>সেভ করুন</Button>
    {error && <p className="form-error" role="alert">{error}</p>}
  </Sheet>;
}
