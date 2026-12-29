import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/button';
import { seedPockets } from '../foundations/db';
import { toPaisa } from '../foundations/money';
import { editOpening, OFFLINE, openingOf } from '../foundations/owner-edit';
import { Sheet, useOwnerSave } from '../foundations/OwnerSheet';
import { PocketMark } from '../foundations/PocketMark';
import { useHisab } from '../foundations/Provider';

import { tx } from '@/i18n/current';
import { pocketLabel } from '../foundations/pocket-label';
const typed = (paisa: number) => (paisa % 100 === 0 ? String(paisa / 100) : (paisa / 100).toFixed(2));

/** শুরুর হিসাব এডিট (ADR-0019): each pocket's opening amount (≥ 0). Only the pockets that changed are sent. */
export function OpeningEdit({ onSaved, onClose }: { onSaved: () => void; onClose: () => void }) {
  const { online } = useHisab();
  const [was, setWas] = useState<Record<string, number> | null>(null);
  const [values, setValues] = useState<Record<string, string>>({});
  const [missing, setMissing] = useState(false);
  const [error, setError] = useState('');
  const { busy, save } = useOwnerSave();
  useEffect(() => {
    if (!online) { setError(OFFLINE()); return; }
    openingOf().then((opening) => {
      if (!opening.id) { setMissing(true); return; }
      setWas(opening.pockets);
      setValues(Object.fromEntries(seedPockets.map((p) => [p.id, typed(opening.pockets[p.id] ?? 0)])));
    }).catch(() => setError(tx('settings.007')));
  }, [online]);
  async function submit() {
    if (!was) return;
    setError('');
    const changed: Record<string, number> = {};
    for (const pocket of seedPockets) {
      let paisa: number;
      try { paisa = toPaisa(values[pocket.id] || '0'); } catch { setError(tx('core.008')); return; }
      if (paisa !== (was[pocket.id] ?? 0)) changed[pocket.id] = paisa;
    }
    if (!Object.keys(changed).length) { onClose(); return; }
    const why = await save(() => editOpening(changed));
    if (why) setError(why); else onSaved();
  }
  return <Sheet title={tx('settings.008')} onClose={onClose}>
    {missing && <p className="field-hint">{tx('core.019')}</p>}
    {was && <>
      <p className="field-hint">{tx('settings.009')}</p>
      {seedPockets.map((pocket) => <label key={pocket.id}><span><PocketMark id={pocket.id} />{pocketLabel(pocket.id)}</span><input className="text-input" aria-label={pocketLabel(pocket.id)} inputMode="decimal" value={values[pocket.id] ?? ''} onChange={(event) => setValues((all) => ({ ...all, [pocket.id]: event.target.value }))} /></label>)}
      <Button variant="ledger" size="touch" disabled={busy} onClick={submit}>{tx('core.021')}</Button>
    </>}
    {error && <p className="form-error" role="alert">{error}</p>}
  </Sheet>;
}
