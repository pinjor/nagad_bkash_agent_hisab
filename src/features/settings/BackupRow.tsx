import { useState } from 'react';
import { DatabaseBackup } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { BACKUP_BAD_RANGE, backupNote, backupWindow, dhakaToday, downloadBackup, type BackupChoice, type BackupRange } from '../foundations/backup';
import { useHisab } from '../foundations/Provider';

const CHOICES: [BackupChoice, string][] = [['all', 'সব সময়'], ['7', '৭ দিন'], ['30', '১ মাস'], ['pick', 'তারিখ বাছুন']];

/** সেটিংস → ডাটা ব্যাকআপ (admins, ADR-0020): when it was last taken, the period (ADR-0023), and ডাউনলোড করুন. */
export function BackupRow({ last, onSaved }: { last: string | null; onSaved: (at: string) => void }) {
  const { online, syncNow } = useHisab();
  const [busy, setBusy] = useState(false);
  const [note, setNote] = useState('');
  const [error, setError] = useState('');
  const [choice, setChoice] = useState<BackupChoice>('all');
  const [from, setFrom] = useState(() => (backupWindow('7', dhakaToday()) as BackupRange).from);
  const [to, setTo] = useState(dhakaToday);
  async function download() {
    if (busy) return;
    const range = backupWindow(choice, dhakaToday(), { from, to });
    if (range === 'bad') { setNote(''); setError(BACKUP_BAD_RANGE()); return; }
    setBusy(true); setNote(''); setError('');
    const result = await downloadBackup({ online, syncNow }, range);
    setBusy(false); setNote(result.note); setError(result.error);
    if (result.at) onSaved(result.at);
  }
  return <article>
    <DatabaseBackup />
    <div>
      <h3>ডাটা ব্যাকআপ</h3><p>{backupNote(last)}</p>
      <div className="segmented backup-choice">{CHOICES.map(([value, label]) => <Button key={value} type="button" variant={choice === value ? 'ledger' : 'ghost'} size="touch" aria-pressed={choice === value} onClick={() => { setChoice(value); setError(''); }}>{label}</Button>)}</div>
      {choice === 'pick' && <div className="backup-dates">
        <label><span>শুরু</span><input type="date" className="text-input" aria-label="শুরু" value={from} onChange={(event) => setFrom(event.target.value)} /></label>
        <label><span>শেষ</span><input type="date" className="text-input" aria-label="শেষ" value={to} onChange={(event) => setTo(event.target.value)} /></label>
      </div>}
      {note && <p className="line-done" role="status">{note}</p>}{error && <p className="form-error" role="alert">{error}</p>}
    </div>
    <Button variant="outline" size="touch" disabled={busy} onClick={download}>{busy ? 'তৈরি হচ্ছে…' : 'ডাউনলোড করুন'}</Button>
  </article>;
}
