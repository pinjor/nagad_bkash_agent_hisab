import { useState } from 'react';
import { X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { seedPockets } from '../foundations/db';
import { phoneDigits, phoneOk, toPaisa } from '../foundations/money';
import { useHisab } from '../foundations/Provider';
import { PocketMark } from '../foundations/PocketMark';
import { editEntry, ownerError, ownerReady, type EntryChange } from '../foundations/owner-edit';
import { kindLabel, type Digits, type Line } from './report-lines';

import { tx } from '@/i18n/current';
import { pocketLabel } from '../foundations/pocket-label';
const ownPhone = (pocket: string) => pocket === 'PHARMA' || pocket === 'MOBILE';

/** হিসাব এডিট (ADR-0017): amount, pocket, and ফোন — or the ওষুধ / মোবাইল text. The kind stays. */
export function EntryEdit({ line, onSaved, onClose }: { line: Line; digits: Digits; onSaved: (next: EntryChange) => void; onClose: () => void }) {
  const { online, syncNow } = useHisab();
  const [pocket, setPocket] = useState(line.pocket_id);
  const [value, setValue] = useState(String(line.amount_paisa / 100));
  const [phone, setPhone] = useState(line.phone ?? '');
  const [item, setItem] = useState(line.party ?? '');
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  function problem(amount: number | null) {
    if (amount == null) return tx('core.008');
    if (!amount) return tx('entry.003');
    if (pocket === 'PHARMA' && !item.trim()) return tx('entry.005');
    if (pocket === 'MOBILE' && !item.trim()) return tx('entry.007');
    if (!ownPhone(pocket) && !phoneOk(phone)) return tx('core.015');
    return '';
  }
  async function save() {
    if (busy) return;
    const amount = (() => { try { return toPaisa(value || '0'); } catch { return null; } })();
    const why = problem(amount);
    if (why) { setError(why); return; }
    setBusy(true); setError('');
    try {
      const ready = await ownerReady({ online, syncNow });
      if (ready) { setError(ready); return; }
      const change: EntryChange = { amount_paisa: amount!, pocket_id: pocket, phone: ownPhone(pocket) ? '' : phone, party: ownPhone(pocket) ? item.trim() : '' };
      const done = await editEntry(line.id, change);
      onSaved({ amount_paisa: done.amount_paisa, pocket_id: done.pocket_id, phone: done.phone, party: done.party });
    } catch (cause) { setError(ownerError(cause)); } finally { setBusy(false); }
  }
  return <div className="modal-shade" onClick={(event) => { event.stopPropagation(); onClose(); }}>
    <section className="wizard" role="dialog" aria-modal="true" aria-label={tx('reports.001')} onClick={(event) => event.stopPropagation()}>
      <div className="wizard-header"><h2>{tx('reports.001')}</h2><Button variant="ghost" size="touch" aria-label={tx('core.028')} onClick={onClose}><X /></Button></div>
      <div className="wizard-content staff-fields">
        <p className="field-hint">{kindLabel[line.txn_type] ?? line.txn_type}</p>
        <div className="pocket-circles entry-pockets" role="group" aria-label={tx('home.011')}>
          {seedPockets.map((one) => <button type="button" key={one.id} className={`pocket-circle ${one.color}${pocket === one.id ? ' on' : ''}`} aria-pressed={pocket === one.id} onClick={() => setPocket(one.id)}><span className="pocket-bubble"><PocketMark id={one.id} /></span><span className="pocket-name">{pocketLabel(one.id)}</span></button>)}
        </div>
        <label><span>{tx('core.034')}</span><input className="text-input" aria-label={tx('core.034')} inputMode="decimal" value={value} onChange={(event) => setValue(event.target.value)} /></label>
        {!ownPhone(pocket) && <label><span>{tx('shell.007')}</span><input className="text-input" aria-label={tx('shell.007')} placeholder={tx('entry.017')} inputMode="tel" maxLength={11} value={phone} onChange={(event) => setPhone(phoneDigits(event.target.value))} /></label>}
        {pocket === 'PHARMA' && <label><span>{tx('reports.002')}</span><input className="text-input" aria-label={tx('reports.002')} placeholder={tx('reports.003')} maxLength={80} value={item} onChange={(event) => setItem(event.target.value)} /></label>}
        {pocket === 'MOBILE' && <label><span>{tx('entry.010')}</span><input className="text-input" aria-label={tx('entry.010')} placeholder={tx('entry.020')} maxLength={80} value={item} onChange={(event) => setItem(event.target.value)} /></label>}
        <Button variant="ledger" size="touch" disabled={busy} onClick={save}>{tx('core.021')}</Button>
        {error && <p className="form-error" role="alert">{error}</p>}
      </div>
    </section>
  </div>;
}
