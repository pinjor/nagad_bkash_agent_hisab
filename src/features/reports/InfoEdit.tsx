import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { editInfo, type InfoChange } from '../foundations/owner-edit';
import { Sheet, useOwnerSave } from '../foundations/OwnerSheet';
import type { InfoRecord } from './tothy-list';

import { tx } from '@/i18n/current';
/** তথ্য এডিট (ADR-0019): নাম, ঠিকানা, মন্তব্য. The phone stays: the photos belong to it. */
export function InfoEdit({ record, onSaved, onClose }: { record: InfoRecord; onSaved: (change: InfoChange) => void; onClose: () => void }) {
  const [name, setName] = useState(record.name);
  const [address, setAddress] = useState(record.address);
  const [remarks, setRemarks] = useState(record.remarks);
  const [error, setError] = useState('');
  const { busy, save } = useOwnerSave();
  async function submit() {
    setError('');
    const change = { name: name.trim(), address: address.trim(), remarks: remarks.trim() };
    if (!change.name) { setError(tx('core.016')); return; }
    const why = await save(() => editInfo(record.txn_id, change));
    if (why) setError(why); else onSaved(change);
  }
  return <Sheet title={tx('reports.004')} onClose={onClose}>
    <p className="field-hint">{tx('shell.007')} {record.phone}</p>
    <label><span>{tx('shell.078')}</span><input className="text-input" aria-label={tx('shell.078')} maxLength={80} value={name} onChange={(event) => setName(event.target.value)} /></label>
    <label><span>{tx('entry.029')}</span><input className="text-input" aria-label={tx('entry.029')} maxLength={200} value={address} onChange={(event) => setAddress(event.target.value)} /></label>
    <label><span>{tx('entry.031')}</span><textarea className="text-input" aria-label={tx('entry.031')} maxLength={300} rows={3} value={remarks} onChange={(event) => setRemarks(event.target.value)} /></label>
    <Button variant="ledger" size="touch" disabled={busy} onClick={submit}>{tx('core.021')}</Button>
    {error && <p className="form-error" role="alert">{error}</p>}
  </Sheet>;
}
