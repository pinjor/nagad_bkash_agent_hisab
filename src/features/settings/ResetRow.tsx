import { useState } from 'react';
import { Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { downloadBackup } from '../foundations/backup';
import { normalizeDigits } from '../foundations/money';
import { Sheet } from '../foundations/OwnerSheet';
import { useHisab } from '../foundations/Provider';
import { ApiError, api, wipeLocal } from '../foundations/sync';
import { RESET_WORD } from '@/i18n/stored';

import { tx } from '@/i18n/current';
const WORD = RESET_WORD;
const DONE = () => tx('settings.027');

/** সেটিংস → রিসেট (শুধু পরীক্ষার জন্য) (ADR-0024, BR-42). Testing only: the owner, while the server allows it. */
export function ResetRow({ onBackup }: { onBackup: (at: string) => void }) {
  const [open, setOpen] = useState(false);
  const [done, setDone] = useState('');
  return <section className="settings-group"><h2>{tx('settings.090')}</h2><div className="settings-list">
    <article><Trash2 /><div><h3>{tx('settings.029')}</h3>{done && <p className="line-done" role="status">{done}</p>}</div>
      <Button variant="outline" size="touch" onClick={() => { setDone(''); setOpen(true); }}>{tx('settings.029')}</Button></article>
  </div>{open && <ResetSheet onClose={() => setOpen(false)} onBackup={onBackup} onDone={() => { setOpen(false); setDone(DONE()); }} />}</section>;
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
    if (word.trim() !== WORD) { setError(tx('settings.030')); return; }
    if (!online) { setError(tx('settings.031')); return; }
    setBusy(true); setNote(''); setError('');
    try {
      await api('/api/reset', { method: 'POST', body: JSON.stringify({ pin: normalizeDigits(pin), confirm: WORD }) });
      await wipeLocal();
      onDone();
      void syncNow();
    } catch (cause) {
      const code = cause instanceof ApiError ? cause.message : '';
      setError(code === 'bad_pin' ? tx('shell.002') : code === 'bad_confirm' ? tx('settings.030') : tx('settings.032'));
    } finally { setBusy(false); }
  }
  return <Sheet title={tx('settings.029')} onClose={onClose}>
    <p className="field-hint">{tx('settings.028')}</p>
    <Button variant="outline" size="touch" disabled={busy} onClick={backup}>{tx('settings.033')}</Button>
    <label><span>{tx('settings.034')}</span><input className="text-input" aria-label={tx('settings.034')} autoComplete="off" value={word} onChange={(event) => setWord(event.target.value)} /></label>
    <label><span>{tx('core.032')}</span><input className="text-input" aria-label={tx('core.032')} type="password" inputMode="numeric" autoComplete="off" maxLength={4} value={pin} onChange={(event) => setPin(event.target.value)} /></label>
    {note && <p className="line-done" role="status">{note}</p>}
    {error && <p className="form-error" role="alert">{error}</p>}
    <Button variant="destructive" size="touch" disabled={busy} onClick={submit}>{tx('settings.035')}</Button>
  </Sheet>;
}
