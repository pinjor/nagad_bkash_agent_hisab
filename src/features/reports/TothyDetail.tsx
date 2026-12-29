import { useEffect, useState } from 'react';
import { Images, Pencil, Trash2, X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { db, queuePhotos, type PhotoKind } from '../foundations/db';
import { number, taka } from '../foundations/money';
import { shrinkImage, PHOTO_MAX_BYTES } from '../foundations/photo-resize';
import { api } from '../foundations/sync';
import { useHisab } from '../foundations/Provider';
import { kindLabel } from '../entry/tothy';
import { infoKindLabel, type InfoRecord } from './tothy-list';
import { InfoEdit } from './InfoEdit';

import { tx } from '@/i18n/current';
// One তথ্য record (BR-36). Only the owner sees and deletes photos; staff see a count.

interface Photo { id: string; kind: PhotoKind; url: string }

async function photoUrl(id: string) {
  const token = (await db.session.get('main'))?.token ?? '';
  const response = await fetch(`/api/photos/${id}`, { headers: token ? { authorization: `Bearer ${token}` } : {}, credentials: 'include' });
  if (!response.ok) throw new Error('photo');
  return URL.createObjectURL(await response.blob());
}

export function TothyDetail({ record: given, onClose }: { record: InfoRecord; onClose: () => void }) {
  const { settings, role, online, syncNow } = useHisab();
  const digits = settings?.digits;
  const owner = role === 'admin';
  const [record, setRecord] = useState(given);
  const [photos, setPhotos] = useState<Photo[]>([]);
  const [count, setCount] = useState(record.photo_count);
  const [big, setBig] = useState<Photo | null>(null);
  const [note, setNote] = useState('');
  const [reload, setReload] = useState(0);
  const [editing, setEditing] = useState(false);
  const editable = owner && record.status === 'active' && !record.pending;

  useEffect(() => {
    if (!online || record.pending) return;
    let live = true;
    const made: string[] = [];
    api<{ found: boolean; photo_count?: number; photos?: { id: string; kind: PhotoKind }[] }>(`/api/customers/${record.phone}`).then(async (hit) => {
      if (!live) return;
      setCount(hit.photo_count ?? 0);
      if (!owner) return;
      const loaded = await Promise.all((hit.photos ?? []).map(async (p) => { const url = await photoUrl(p.id).catch(() => ''); if (url) made.push(url); return { ...p, url }; }));
      if (live) setPhotos(loaded.filter((p) => p.url));
    }).catch(() => undefined);
    return () => { live = false; made.forEach((u) => URL.revokeObjectURL(u)); };
  }, [online, owner, record.phone, record.pending, reload]);

  async function remove(p: Photo) {
    if (!window.confirm(tx('reports.036'))) return;
    try { await api(`/api/photos/${p.id}`, { method: 'DELETE' }); setBig(null); setReload((n) => n + 1); } catch { setNote(tx('reports.037')); }
  }
  async function add(files: FileList | null) {
    setNote('');
    const picked: { kind: PhotoKind; blob: Blob }[] = [];
    for (const file of Array.from(files ?? [])) {
      try { const blob = await shrinkImage(file); if (blob.size <= PHOTO_MAX_BYTES) picked.push({ kind: count + picked.length === 0 ? 'nid' : 'photo', blob }); else setNote(tx('entry.026')); } catch { setNote(tx('entry.026')); }
    }
    if (!picked.length) return;
    await queuePhotos(record.phone, picked);
    setNote(tx('reports.038', { p: number(picked.length, digits) }));
    await syncNow();
    setReload((n) => n + 1);
  }

  return <div className="modal-shade" onClick={onClose}><section className="wizard tothy-detail" role="dialog" aria-modal="true" aria-label={record.name} onClick={(e) => e.stopPropagation()}>
    <div className="wizard-header"><h2>{record.name}</h2><Button variant="ghost" size="touch" aria-label={tx('core.028')} onClick={onClose}><X /></Button></div>
    <div className="wizard-content">
      {record.status === 'void' && <p className="tothy-badge void">{tx('reports.019')}</p>}
      {editable && <Button variant="outline" size="touch" aria-label={tx('reports.004')} onClick={() => { setNote(''); setEditing(true); }}><Pencil />{tx('khata.052')}</Button>}
      <div className="send-row"><span>{tx('shell.007')}</span><b>{record.phone}</b></div>
      <div className="send-row"><span>{tx('reports.039')}</span><b>{taka(record.amount_paisa, digits)} · {infoKindLabel[record.txn_type] ?? record.txn_type}</b></div>
      {record.address && <div className="send-row"><span>{tx('entry.029')}</span><b>{record.address}</b></div>}
      {record.remarks && <div className="send-row"><span>{tx('entry.031')}</span><b>{record.remarks}</b></div>}
      {record.writer && <div className="send-row"><span>{tx('reports.040')}</span><b>{record.writer}</b></div>}
      <h3>{tx('entry.012')}</h3>
      {owner ? (photos.length ? <div className="tothy-photos">{photos.map((p) => <figure key={p.id} className="tothy-thumb"><button type="button" className="tothy-open" onClick={() => setBig(p)}><img src={p.url} alt={kindLabel[p.kind]} /></button><span className="tothy-kind">{kindLabel[p.kind]}</span></figure>)}</div> : <p className="field-hint">{record.pending ? tx('reports.042') : tx('reports.043')}</p>)
        : <p className="field-hint">{tx('reports.041', { p: count })}</p>}
      <label className="tothy-btn"><Images /><span>{tx('reports.044')}</span><input type="file" accept="image/*" multiple hidden onChange={(e) => { void add(e.target.files); e.target.value = ''; }} /></label>
      {note && <p className="field-hint" role="status">{note}</p>}
    </div>
    {editing && <InfoEdit record={record} onClose={() => setEditing(false)} onSaved={(change) => { setEditing(false); setRecord((r) => ({ ...r, ...change })); setNote(tx('khata.057')); void syncNow(); }} />}
    {big && <div className="modal-shade tothy-big" onClick={() => setBig(null)}><figure onClick={(e) => e.stopPropagation()}>
      <img src={big.url} alt={kindLabel[big.kind]} />
      <figcaption>{kindLabel[big.kind]}<Button variant="outline" size="touch" onClick={() => void remove(big)}><Trash2 />{tx('shell.042')}</Button></figcaption>
    </figure></div>}
  </section></div>;
}
