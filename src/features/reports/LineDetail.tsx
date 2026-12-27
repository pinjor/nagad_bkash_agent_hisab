import { useEffect, useState } from 'react';
import { Pencil, Trash2, X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { taka } from '../foundations/money';
import { useHisab } from '../foundations/Provider';
import { editHistory, ownerError, ownerReady, voidEntry, type EditRecord, type EntryChange } from '../foundations/owner-edit';
import { counted, dharTypes, editableTypes, LineCard, pocketName, type Digits, type Line } from './report-lines';
import { EntryEdit } from './EntryEdit';

function when(at: string) {
  return new Date(at).toLocaleString('bn-BD', { timeZone: 'Asia/Dhaka', day: 'numeric', month: 'long', hour: 'numeric', minute: '2-digit' });
}
/** One history row, e.g. "এডিট: টাকা ৳৪০০ → ৳৫০০, পকেট হাতে নগদ → বিকাশ · মালিক · ২৭ ডিসেম্বর ৪:৩৫ PM". */
export function historyText(record: EditRecord, digits: Digits) {
  const who = `${record.actor || 'কে বদলেছে জানা নেই'} · ${when(record.at)}`;
  if (record.action === 'void') return `বাতিল · ${who}`;
  const was = record.before as Partial<EntryChange>;
  const now = record.after as Partial<EntryChange>;
  const parts: string[] = [];
  if (was.amount_paisa !== now.amount_paisa) parts.push(`টাকা ${taka(Number(was.amount_paisa ?? 0), digits)} → ${taka(Number(now.amount_paisa ?? 0), digits)}`);
  if (was.pocket_id !== now.pocket_id) parts.push(`পকেট ${pocketName[was.pocket_id ?? ''] ?? '—'} → ${pocketName[now.pocket_id ?? ''] ?? '—'}`);
  if ((was.phone ?? '') !== (now.phone ?? '')) parts.push(`ফোন ${was.phone || '—'} → ${now.phone || '—'}`);
  if ((was.party ?? '') !== (now.party ?? '')) parts.push(`নাম ${was.party || '—'} → ${now.party || '—'}`);
  return `এডিট: ${parts.join(', ') || 'কিছু বদলায়নি'} · ${who}`;
}

/** A রিপোর্ট line opened by the owner (ADR-0017): এডিট and মুছুন (বাতিল) for entries, history for all. */
export function LineDetail({ line, digits, onChanged, onClose }: { line: Line; digits: Digits; onChanged: () => void; onClose: () => void }) {
  const { online, syncNow } = useHisab();
  const [current, setCurrent] = useState(line);
  const [history, setHistory] = useState<EditRecord[]>([]);
  const [editing, setEditing] = useState(false);
  const [asking, setAsking] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [note, setNote] = useState('');
  const loadHistory = () => editHistory('transaction', line.id).then(setHistory).catch(() => undefined);
  useEffect(() => { void loadHistory(); }, [line.id]);
  const changed = () => { onChanged(); void syncNow(); void loadHistory(); };
  async function cancel() {
    setAsking(false);
    setError(''); setNote('');
    setBusy(true);
    try {
      const why = await ownerReady({ online, syncNow });
      if (why) { setError(why); return; }
      await voidEntry(line.id);
      setCurrent((row) => ({ ...row, status: 'void' }));
      changed();
    } catch (cause) { setError(ownerError(cause)); } finally { setBusy(false); }
  }
  const saved = (next: EntryChange) => {
    setEditing(false);
    setCurrent((row) => ({ ...row, ...next, edited: true }));
    setNote('বদলানো হয়েছে');
    changed();
  };
  const active = counted(current);
  return <div className="modal-shade" onClick={onClose}>
    <section className="wizard" role="dialog" aria-modal="true" aria-label="হিসাবের বিস্তারিত" onClick={(event) => event.stopPropagation()}>
      <div className="wizard-header"><h2>হিসাবের বিস্তারিত</h2><Button variant="ghost" size="touch" aria-label="বন্ধ করুন" onClick={onClose}><X /></Button></div>
      <div className="wizard-content">
        <article className={`hisab-card${active ? '' : ' void'}`}><LineCard line={current} digits={digits} /></article>
        {!active && <p className="line-done">বাতিল হয়েছে</p>}
        {active && note && <p className="line-done" role="status">{note}</p>}
        {active && dharTypes.has(current.txn_type) && <p className="field-hint">খাতা থেকে বদলান</p>}
        {active && editableTypes.has(current.txn_type) && <div className="staff-actions">
          <Button variant="outline" size="touch" disabled={busy} onClick={() => { setError(''); setNote(''); setEditing(true); }}><Pencil />এডিট</Button>
          <Button variant="outline" size="touch" className="staff-off-button" disabled={busy} onClick={() => { setError(''); setAsking(true); }}><Trash2 />মুছুন</Button>
        </div>}
        {error && <p className="form-error" role="alert">{error}</p>}
        {history.length > 0 && <ul className="timeline" aria-label="বদলের ইতিহাস">{history.map((record, index) => <li key={`${record.at}-${index}`}>{historyText(record, digits)}</li>)}</ul>}
      </div>
    </section>
    {editing && <EntryEdit line={current} digits={digits} onSaved={saved} onClose={() => setEditing(false)} />}
    {asking && <div className="modal-shade" onClick={(event) => { event.stopPropagation(); setAsking(false); }}>
      <section className="wizard" role="alertdialog" aria-modal="true" aria-label="এই হিসাব বাতিল করবেন?" onClick={(event) => event.stopPropagation()}>
        <div className="wizard-content">
          <h2>এই হিসাব বাতিল করবেন?</h2>
          <p>টাকা পকেটে ফিরে যাবে। রিপোর্টে বাতিল লেখা থাকবে।</p>
          <div className="staff-actions">
            <Button variant="outline" size="touch" onClick={() => setAsking(false)}>থাক</Button>
            <Button variant="destructive" size="touch" onClick={cancel}>মুছুন</Button>
          </div>
        </div>
      </section>
    </div>}
  </div>;
}
