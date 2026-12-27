import { useState } from 'react';
import { X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { seedPockets } from '../foundations/db';
import { phoneDigits, phoneOk, toPaisa } from '../foundations/money';
import { useHisab } from '../foundations/Provider';
import { PocketMark } from '../foundations/PocketMark';
import { editEntry, ownerError, ownerReady, type EntryChange } from '../foundations/owner-edit';
import { kindLabel, type Digits, type Line } from './report-lines';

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
    if (amount == null) return 'সঠিক টাকা লিখুন';
    if (!amount) return 'টাকার পরিমাণ দিন';
    if (pocket === 'PHARMA' && !item.trim()) return 'ওষুধের নাম দিন';
    if (pocket === 'MOBILE' && !item.trim()) return 'মোবাইলের নাম দিন';
    if (!ownPhone(pocket) && !phoneOk(phone)) return 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে';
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
    <section className="wizard" role="dialog" aria-modal="true" aria-label="হিসাব এডিট" onClick={(event) => event.stopPropagation()}>
      <div className="wizard-header"><h2>হিসাব এডিট</h2><Button variant="ghost" size="touch" aria-label="বন্ধ করুন" onClick={onClose}><X /></Button></div>
      <div className="wizard-content staff-fields">
        <p className="field-hint">{kindLabel[line.txn_type] ?? line.txn_type}</p>
        <div className="pocket-circles entry-pockets" role="group" aria-label="পকেট">
          {seedPockets.map((one) => <button type="button" key={one.id} className={`pocket-circle ${one.color}${pocket === one.id ? ' on' : ''}`} aria-pressed={pocket === one.id} onClick={() => setPocket(one.id)}><span className="pocket-bubble"><PocketMark id={one.id} /></span><span className="pocket-name">{one.name_bn}</span></button>)}
        </div>
        <label><span>টাকার পরিমাণ</span><input className="text-input" aria-label="টাকার পরিমাণ" inputMode="decimal" value={value} onChange={(event) => setValue(event.target.value)} /></label>
        {!ownPhone(pocket) && <label><span>ফোন</span><input className="text-input" aria-label="ফোন" placeholder="ফোন নম্বর, ০১ দিয়ে ১১ সংখ্যা" inputMode="tel" maxLength={11} value={phone} onChange={(event) => setPhone(phoneDigits(event.target.value))} /></label>}
        {pocket === 'PHARMA' && <label><span>ওষুধের নাম ও পরিমাণ</span><input className="text-input" aria-label="ওষুধের নাম ও পরিমাণ" placeholder="যেমন নাপা × ২" maxLength={80} value={item} onChange={(event) => setItem(event.target.value)} /></label>}
        {pocket === 'MOBILE' && <label><span>মোবাইলের নাম</span><input className="text-input" aria-label="মোবাইলের নাম" placeholder="যেমন Symphony Z60" maxLength={80} value={item} onChange={(event) => setItem(event.target.value)} /></label>}
        <Button variant="ledger" size="touch" disabled={busy} onClick={save}>সেভ করুন</Button>
        {error && <p className="form-error" role="alert">{error}</p>}
      </div>
    </section>
  </div>;
}
