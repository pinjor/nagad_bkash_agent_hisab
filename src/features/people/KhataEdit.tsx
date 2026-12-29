import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { seedPockets } from '../foundations/db';
import { phoneDigits, phoneOk, taka, toPaisa } from '../foundations/money';
import { useHisab } from '../foundations/Provider';
import { PocketMark } from '../foundations/PocketMark';
import { editLoan, editPerson } from '../foundations/owner-edit';
import { Sheet, useOwnerSave } from '../foundations/OwnerSheet';
import { dhakaDay, dueStamp, loanPocket, type Loan, type PersonGroup } from './khata-shared';

import { currentLang, tx } from '@/i18n/current';
import { pocketName } from '@/i18n/formats';
/** মানুষ এডিট (ADR-0018): name and phone (empty or BR-30). */
export function PersonEdit({ person, onSaved, onClose }: { person: PersonGroup; onSaved: () => void; onClose: () => void }) {
  const [name, setName] = useState(person.name);
  const [phone, setPhone] = useState(person.phone);
  const [error, setError] = useState('');
  const { busy, save } = useOwnerSave();
  async function submit() {
    setError('');
    const clean = name.trim();
    if (!clean) { setError(tx('core.016')); return; }
    if (phone && !phoneOk(phone)) { setError(tx('core.015')); return; }
    const why = await save(() => editPerson(person.id, { name: clean, phone }));
    if (why) setError(why); else onSaved();
  }
  return <Sheet title={tx('khata.053')} onClose={onClose}>
    <label><span>{tx('shell.078')}</span><input className="text-input" aria-label={tx('shell.078')} maxLength={80} value={name} onChange={(event) => setName(event.target.value)} /></label>
    <label><span>{tx('shell.007')}</span><input className="text-input" aria-label={tx('shell.007')} placeholder={tx('entry.017')} inputMode="tel" maxLength={11} value={phone} onChange={(event) => setPhone(phoneDigits(event.target.value))} /></label>
    <Button variant="ledger" size="touch" disabled={busy} onClick={submit}>{tx('core.021')}</Button>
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
    if (amount == null) { setError(tx('core.008')); return; }
    if (!amount) { setError(tx('entry.003')); return; }
    if (amount < paid) { setError(tx('core.020', { repaid })); return; }
    const why = await save(() => editLoan(loan.id, { principal_paisa: amount, pocket_id: pocket, due_at: dueStamp(due) }), repaid);
    if (why) setError(why); else onSaved();
  }
  return <Sheet title={tx('khata.055')} onClose={onClose}>
    <p className="field-hint">{loan.direction === 'lend' ? tx('home.006') : tx('home.007')}</p>
    <div className="pocket-circles entry-pockets" role="group" aria-label={tx('khata.078')}>
      {seedPockets.filter((one) => loanPocket(one.id, loan.direction)).map((one) => <button type="button" key={one.id} className={`pocket-circle ${one.color}${pocket === one.id ? ' on' : ''}`} aria-pressed={pocket === one.id} onClick={() => setPocket(one.id)}><span className="pocket-bubble"><PocketMark id={one.id} /></span><span className="pocket-name">{pocketName(currentLang(), one.id, one.name_bn)}</span></button>)}
    </div>
    <label><span>{tx('core.034')}</span><input className="text-input" aria-label={tx('core.034')} inputMode="decimal" value={value} onChange={(event) => setValue(event.target.value)} /></label>
    {paid > 0 && <p className="field-hint">{tx('khata.056', { repaid })}</p>}
    <label><span>{tx('khata.013')}</span><input className="text-input" type="date" aria-label={tx('khata.013')} value={due} onChange={(event) => setDue(event.target.value)} /></label>
    <Button variant="ledger" size="touch" disabled={busy} onClick={submit}>{tx('core.021')}</Button>
    {error && <p className="form-error" role="alert">{error}</p>}
  </Sheet>;
}
