import { useState } from 'react';
import { DatabaseBackup } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { backupNote, downloadBackup } from '../foundations/backup';
import { useHisab } from '../foundations/Provider';

/** সেটিংস → ডাটা ব্যাকআপ (owner, ADR-0020): when it was last taken, and ডাউনলোড করুন. */
export function BackupRow({ last, onSaved }: { last: string | null; onSaved: (at: string) => void }) {
  const { online, syncNow } = useHisab();
  const [busy, setBusy] = useState(false);
  const [note, setNote] = useState('');
  const [error, setError] = useState('');
  async function download() {
    if (busy) return;
    setBusy(true); setNote(''); setError('');
    const result = await downloadBackup({ online, syncNow });
    setBusy(false); setNote(result.note); setError(result.error);
    if (result.at) onSaved(result.at);
  }
  return <article>
    <DatabaseBackup />
    <div><h3>ডাটা ব্যাকআপ</h3><p>{backupNote(last)}</p>{note && <p className="line-done" role="status">{note}</p>}{error && <p className="form-error" role="alert">{error}</p>}</div>
    <Button variant="outline" size="touch" disabled={busy} onClick={download}>{busy ? 'তৈরি হচ্ছে…' : 'ডাউনলোড করুন'}</Button>
  </article>;
}
