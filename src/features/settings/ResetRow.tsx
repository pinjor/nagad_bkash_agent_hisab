import { useState } from 'react';
import { Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { downloadBackup } from '../foundations/backup';
import { normalizeDigits } from '../foundations/money';
import { Sheet } from '../foundations/OwnerSheet';
import { useHisab } from '../foundations/Provider';
import { ApiError, api, wipeLocal } from '../foundations/sync';

const WORD = 'রিসেট';
const DONE = 'সব ডাটা মুছে ফেলা হয়েছে';

/** সেটিংস → রিসেট (শুধু পরীক্ষার জন্য) (ADR-0024, BR-42). Testing only: the owner, while the server allows it. */
export function ResetRow({ onBackup }: { onBackup: (at: string) => void }) {
  const [open, setOpen] = useState(false);
  const [done, setDone] = useState('');
  return <section className="settings-group"><h2>রিসেট (শুধু পরীক্ষার জন্য)</h2><div className="settings-list">
    <article><Trash2 /><div><h3>সব ডাটা মুছুন</h3>{done && <p className="line-done" role="status">{done}</p>}</div>
      <Button variant="outline" size="touch" onClick={() => { setDone(''); setOpen(true); }}>সব ডাটা মুছুন</Button></article>
  </div>{open && <ResetSheet onClose={() => setOpen(false)} onBackup={onBackup} onDone={() => { setOpen(false); setDone(DONE); }} />}</section>;
}

function ResetSheet({ onClose, onDone, onBackup }: { onClose: () => void; onDone: () => void; onBackup: (at: string) => void }) {
  const { online, syncNow } = useHisab();
  const [word, setWord] = useState('');
  const [pin, setPin] = useState('');
  const [busy, setBusy] = useState(false);
  const [note, setNote] = useState('');
  const [error, setError] = useState('');
  async function backup() {
    if (busy) return;
    setBusy(true); setNote(''); setError('');
    const result = await downloadBackup({ online, syncNow });
    setBusy(false); setNote(result.note); setError(result.error);
    if (result.at) onBackup(result.at);
  }
  async function submit() {
    if (busy) return;
    if (word.trim() !== WORD) { setError('রিসেট লিখুন'); return; }
    if (!online) { setError('রিসেট করতে ইন্টারনেট লাগবে'); return; }
    setBusy(true); setNote(''); setError('');
    try {
      await api('/api/reset', { method: 'POST', body: JSON.stringify({ pin: normalizeDigits(pin), confirm: WORD }) });
      await wipeLocal();
      onDone();
      void syncNow();
    } catch (cause) {
      const code = cause instanceof ApiError ? cause.message : '';
      setError(code === 'bad_pin' ? 'পিন মিলেনি' : code === 'bad_confirm' ? 'রিসেট লিখুন' : 'রিসেট হয়নি');
    } finally { setBusy(false); }
  }
  return <Sheet title="সব ডাটা মুছুন" onClose={onClose}>
    <p className="field-hint">সব হিসাব, খাতা, তথ্য, ছবি আর শুরুর হিসাব মুছে যাবে। কর্মচারী আর দোকানের নাম থাকবে। এটা আর ফেরত আনা যাবে না।</p>
    <Button variant="outline" size="touch" disabled={busy} onClick={backup}>আগে ব্যাকআপ নিন</Button>
    <label><span>নিশ্চিত করতে লিখুন: রিসেট</span><input className="text-input" aria-label="নিশ্চিত করতে লিখুন: রিসেট" autoComplete="off" value={word} onChange={(event) => setWord(event.target.value)} /></label>
    <label><span>পিন</span><input className="text-input" aria-label="পিন" type="password" inputMode="numeric" autoComplete="off" maxLength={4} value={pin} onChange={(event) => setPin(event.target.value)} /></label>
    {note && <p className="line-done" role="status">{note}</p>}
    {error && <p className="form-error" role="alert">{error}</p>}
    <Button variant="destructive" size="touch" disabled={busy} onClick={submit}>সব মুছে ফেলুন</Button>
  </Sheet>;
}
