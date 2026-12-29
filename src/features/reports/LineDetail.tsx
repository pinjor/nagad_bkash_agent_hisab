import { useEffect, useState } from 'react';
import { Pencil, Trash2, X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { taka } from '../foundations/money';
import { useHisab } from '../foundations/Provider';
import { editHistory, ownerError, ownerReady, voidEntry, type EditRecord, type EntryChange } from '../foundations/owner-edit';
import { counted, dharTypes, editableTypes, LineCard, pocketName, type Digits, type Line } from './report-lines';
import { EntryEdit } from './EntryEdit';

import { currentLang, tx } from '@/i18n/current';
import { formatDate } from '@/i18n/formats';
function when(at: string) {
  return formatDate(currentLang(), at, 'longStamp');
}
/** One history row, e.g. "এডিট: টাকা ৳৪০০ → ৳৫০০, পকেট হাতে নগদ → বিকাশ · মালিক · ২৭ ডিসেম্বর ৪:৩৫ PM". */
export function historyText(record: EditRecord, digits: Digits) {
  const who = tx('khata.080', { p: record.actor || tx('reports.062'), p2: when(record.at) });
  if (record.action === 'void') return tx('reports.006', { who });
  const was = record.before as Partial<EntryChange>;
  const now = record.after as Partial<EntryChange>;
  const parts: string[] = [];
  if (was.amount_paisa !== now.amount_paisa) parts.push(tx('reports.007', { p: taka(Number(was.amount_paisa ?? 0), digits), p2: taka(Number(now.amount_paisa ?? 0), digits) }));
  if (was.pocket_id !== now.pocket_id) parts.push(tx('reports.008', { p: pocketName[was.pocket_id ?? ''] ?? '—', p2: pocketName[now.pocket_id ?? ''] ?? '—' }));
  if ((was.phone ?? '') !== (now.phone ?? '')) parts.push(tx('reports.009', { p: was.phone || '—', p2: now.phone || '—' }));
  if ((was.party ?? '') !== (now.party ?? '')) parts.push(tx('reports.010', { p: was.party || '—', p2: now.party || '—' }));
  return tx('reports.011', { p: parts.join(', ') || tx('reports.063'), who });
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
    setNote(tx('khata.057'));
    changed();
  };
  const active = counted(current);
  return <div className="modal-shade" onClick={onClose}>
    <section className="wizard" role="dialog" aria-modal="true" aria-label={tx('reports.014')} onClick={(event) => event.stopPropagation()}>
      <div className="wizard-header"><h2>{tx('reports.014')}</h2><Button variant="ghost" size="touch" aria-label={tx('core.028')} onClick={onClose}><X /></Button></div>
      <div className="wizard-content">
        <article className={`hisab-card${active ? '' : ' void'}`}><LineCard line={current} digits={digits} /></article>
        {!active && <p className="line-done">{tx('khata.058')}</p>}
        {active && note && <p className="line-done" role="status">{note}</p>}
        {active && dharTypes.has(current.txn_type) && <p className="field-hint">{tx('reports.015')}</p>}
        {active && editableTypes.has(current.txn_type) && <div className="staff-actions">
          <Button variant="outline" size="touch" disabled={busy} onClick={() => { setError(''); setNote(''); setEditing(true); }}><Pencil />{tx('khata.052')}</Button>
          <Button variant="outline" size="touch" className="staff-off-button" disabled={busy} onClick={() => { setError(''); setAsking(true); }}><Trash2 />{tx('shell.042')}</Button>
        </div>}
        {error && <p className="form-error" role="alert">{error}</p>}
        {history.length > 0 && <ul className="timeline" aria-label={tx('reports.016')}>{history.map((record, index) => <li key={`${record.at}-${index}`}>{historyText(record, digits)}</li>)}</ul>}
      </div>
    </section>
    {editing && <EntryEdit line={current} digits={digits} onSaved={saved} onClose={() => setEditing(false)} />}
    {asking && <div className="modal-shade" onClick={(event) => { event.stopPropagation(); setAsking(false); }}>
      <section className="wizard" role="alertdialog" aria-modal="true" aria-label={tx('reports.012')} onClick={(event) => event.stopPropagation()}>
        <div className="wizard-content">
          <h2>{tx('reports.012')}</h2>
          <p>{tx('reports.013')}</p>
          <div className="staff-actions">
            <Button variant="outline" size="touch" onClick={() => setAsking(false)}>{tx('shell.043')}</Button>
            <Button variant="destructive" size="touch" onClick={cancel}>{tx('shell.042')}</Button>
          </div>
        </div>
      </section>
    </div>}
  </div>;
}
