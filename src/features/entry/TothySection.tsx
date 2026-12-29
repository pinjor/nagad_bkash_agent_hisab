import { useEffect, useRef, useState } from 'react';
import { Camera, ChevronDown, IdCard, Images, X } from 'lucide-react';
import type { PhotoKind } from '../foundations/db';
import { phoneDigits, phoneOk, type Digits } from '../foundations/money';
import { PHOTO_MAX_BYTES, shrinkImage } from '../foundations/photo-resize';
import { api } from '../foundations/sync';
import { kindLabel, ownPhone, tothyPhone, type TothyPhoto, type TothyValue } from './tothy';

import { tx } from '@/i18n/current';
// তথ্য (BR-36): optional customer details saved with the entry. Saving the entry saves them.

interface Props { pocket: string; entryPhone: string; value: TothyValue; onChange: (v: TothyValue) => void; online: boolean; digits: Digits | undefined }

const kindOrder: PhotoKind[] = ['nid', 'photo', 'birth', 'other'];

export function TothySection({ pocket, entryPhone, value, onChange, online, digits }: Props) {
  const [known, setKnown] = useState(0);
  const [problem, setProblem] = useState('');
  const latest = useRef(value);
  latest.current = value;
  const phone = tothyPhone(value, pocket, entryPhone);
  const set = (patch: Partial<TothyValue>) => onChange({ ...latest.current, ...patch });

  useEffect(() => {
    setKnown(0);
    if (!value.open || !online || !phoneOk(phone)) return;
    let live = true;
    api<{ found: boolean; name?: string; address?: string; photo_count?: number }>(`/api/customers/${phone}`).then((hit) => {
      if (!live || !hit.found) return;
      setKnown(hit.photo_count ?? 0);
      const now = latest.current;
      if (!now.name.trim() && !now.address.trim()) onChange({ ...now, name: hit.name ?? '', address: hit.address ?? '' });
    }).catch(() => undefined);
    return () => { live = false; };
  }, [value.open, online, phone]); // eslint-disable-line react-hooks/exhaustive-deps

  async function add(files: FileList | null) {
    setProblem('');
    const picked: TothyPhoto[] = [];
    for (const file of Array.from(files ?? [])) {
      try {
        const blob = await shrinkImage(file);
        if (blob.size > PHOTO_MAX_BYTES) { setProblem(tx('entry.026')); continue; }
        const kind: PhotoKind = latest.current.photos.length + picked.length === 0 ? 'nid' : 'photo';
        picked.push({ kind, blob, url: URL.createObjectURL(blob) });
      } catch { setProblem(tx('entry.026')); }
    }
    if (picked.length) set({ photos: [...latest.current.photos, ...picked] });
  }
  const cycle = (i: number) => set({ photos: value.photos.map((p, n) => (n === i ? { ...p, kind: kindOrder[(kindOrder.indexOf(p.kind) + 1) % kindOrder.length]! } : p)) });
  const remove = (i: number) => { URL.revokeObjectURL(value.photos[i]?.url ?? ''); set({ photos: value.photos.filter((_, n) => n !== i) }); };

  return <section className="send-card tothy">
    <button type="button" className="tothy-toggle" aria-expanded={value.open} onClick={() => set({ open: !value.open })}>
      <IdCard /><span>{tx('entry.027')}</span><ChevronDown className={value.open ? 'up' : ''} />
    </button>
    {value.open && <>
      {ownPhone(pocket) && <section className="send-block">
        <p>{tx('shell.007')}<i className="need" aria-hidden>*</i></p>
        <input className="send-phone" aria-label={tx('entry.011')} placeholder={tx('entry.017')} inputMode="tel" maxLength={11} value={value.phone} onChange={(e) => set({ phone: phoneDigits(e.target.value) })} />
      </section>}
      <section className="send-block">
        <p>{tx('shell.078')}<i className="need" aria-hidden>*</i></p>
        <input className="send-phone" aria-label={tx('shell.078')} maxLength={80} value={value.name} onChange={(e) => set({ name: e.target.value })} />
      </section>
      <section className="send-block">
        <p>{tx('entry.029')}</p>
        <input className="send-phone" aria-label={tx('entry.029')} maxLength={200} value={value.address} onChange={(e) => set({ address: e.target.value })} />
      </section>
      <section className="send-block">
        <p>{tx('entry.031')}</p>
        <input className="send-phone" aria-label={tx('entry.031')} maxLength={300} value={value.remarks} onChange={(e) => set({ remarks: e.target.value })} />
      </section>
      <section className="send-block">
        <p>{tx('entry.012')}</p>
        {known > 0 && <small className="tothy-note">{tx('entry.033', { p: known })}</small>}
        {value.photos.length > 0 && <div className="tothy-photos">
          {value.photos.map((p, i) => <figure key={p.url} className="tothy-thumb">
            <img src={p.url} alt={kindLabel[p.kind]} />
            <button type="button" className="tothy-kind" onClick={() => cycle(i)}>{kindLabel[p.kind]}</button>
            <button type="button" className="tothy-remove" aria-label={tx('entry.036')} onClick={() => remove(i)}><X /></button>
          </figure>)}
        </div>}
        <div className="tothy-pick">
          <label className="tothy-btn"><Camera /><span>{tx('entry.034')}</span><input type="file" accept="image/*" capture="environment" multiple hidden onChange={(e) => { void add(e.target.files); e.target.value = ''; }} /></label>
          <label className="tothy-btn"><Images /><span>{tx('entry.035')}</span><input type="file" accept="image/*" multiple hidden onChange={(e) => { void add(e.target.files); e.target.value = ''; }} /></label>
        </div>
        {problem && <p className="form-error" role="alert">{problem}</p>}
      </section>
    </>}
  </section>;
}
