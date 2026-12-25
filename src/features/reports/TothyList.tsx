import { useEffect, useState } from 'react';
import { useLiveQuery } from 'dexie-react-hooks';
import { Link } from '@tanstack/react-router';
import { IdCard, Search } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { db } from '../foundations/db';
import { PocketMark } from '../foundations/PocketMark';
import { number, taka } from '../foundations/money';
import { api } from '../foundations/sync';
import { useHisab } from '../foundations/Provider';
import { TothyDetail } from './TothyDetail';
import { infoKindLabel, infoWindow, mergeInfo, rowBadges, type InfoRecord } from './tothy-list';

// রিপোর্ট → তথ্য (BR-36): the shop's customer records, newest first.

const ranges = [{ id: 'today', label: 'আজ' }, { id: '7', label: '৭ দিন' }, { id: '30', label: '৩০ দিন' }, { id: 'all', label: 'সব' }] as const;
const dhakaToday = () => new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Dhaka' });
const stamp = (ms: number) => new Date(ms).toLocaleString('bn-BD', { timeZone: 'Asia/Dhaka', day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' });

export function TothyList() {
  const { settings, online } = useHisab();
  const digits = settings?.digits;
  const [range, setRange] = useState('30');
  const [q, setQ] = useState('');
  const [server, setServer] = useState<InfoRecord[]>([]);
  const [error, setError] = useState('');
  const [open, setOpen] = useState<InfoRecord | null>(null);
  const [reload, setReload] = useState(0);
  const local = useLiveQuery(async () => {
    const [infos, txns, legs, photos] = await Promise.all([db.txn_info.toArray(), db.transactions.toArray(), db.txn_legs.toArray(), db.photos.toArray()]);
    const pending = infos.flatMap((info): InfoRecord[] => {
      const txn = txns.find((t) => t.id === info.txn_id);
      if (!txn) return [];
      const leg = legs.find((l) => l.txn_id === txn.id);
      return [{ txn_id: info.txn_id, date: txn.date, created_at: info.created_at, txn_type: txn.txn_type, amount_paisa: txn.amount_paisa, pocket_id: leg?.pocket_id ?? '', status: txn.status, phone: info.phone, name: info.name, address: info.address, remarks: info.remarks, writer: info.writer ?? '', photo_count: 0, pending: true }];
    });
    return { pending, waiting: new Set(photos.map((p) => p.phone)) };
  }, []);

  useEffect(() => {
    if (!online) return;
    const { from, to } = infoWindow(range, dhakaToday());
    const query = new URLSearchParams({ from, to, q: q.trim() });
    let live = true;
    const timer = setTimeout(() => {
      api<{ records: InfoRecord[] }>(`/api/info?${query}`).then((body) => { if (live) { setServer(body.records); setError(''); } }).catch(() => live && setError('তথ্য আসেনি'));
    }, q ? 300 : 0);
    return () => { live = false; clearTimeout(timer); };
  }, [online, range, q, reload]);

  const needle = q.trim().toLowerCase();
  const pending = (local?.pending ?? []).filter((r) => !needle || r.name.toLowerCase().includes(needle) || r.phone.includes(needle));
  const rows = mergeInfo(server, pending);
  const waiting = local?.waiting ?? new Set<string>();

  return <div className="report-page tothy-list">
    <div className="tothy-head">
      <label className="tothy-search"><Search /><input aria-label="তথ্য খুঁজুন" placeholder="নাম বা ফোন" value={q} onChange={(e) => setQ(e.target.value)} /></label>
      <Button asChild variant="ledger" size="touch"><Link to="/info"><IdCard />তথ্য +</Link></Button>
    </div>
    <div className="khata-tabs tothy-ranges" role="group" aria-label="সময়">
      {ranges.map((r) => <Button key={r.id} variant={range === r.id ? 'ledger' : 'outline'} size="touch" aria-pressed={range === r.id} onClick={() => setRange(r.id)}>{r.label}</Button>)}
    </div>
    {error && <p className="form-error">{error}</p>}
    {!online && <p className="field-hint">অফলাইন। ফোনে যা আছে সেটাই দেখাচ্ছে।</p>}
    {rows.length === 0 ? <p className="khata-empty">এখনো কোনো তথ্য নেই</p> : <p className="field-hint">{number(rows.length, digits)}টি তথ্য</p>}
    <div className="hisab-cards">{rows.map((r) => <button type="button" key={r.txn_id} className="hisab-card tothy-row" onClick={() => setOpen(r)}>
      <header><strong>{r.name}</strong><b className={r.txn_type === 'CASH_OUT' ? 'money-took' : 'money-gave'}>{taka(r.amount_paisa, digits)}</b></header>
      <span className="tothy-meta"><PocketMark id={r.pocket_id} />{r.phone} · {infoKindLabel[r.txn_type] ?? r.txn_type} · {stamp(r.created_at)}</span>
      <span className="tothy-meta">{r.photo_count > 0 && <>ছবি {number(r.photo_count, digits)} টি</>}{rowBadges(r, waiting).map((b) => <i key={b} className={`tothy-badge${b === 'বাতিল' ? ' void' : ''}`}>{b}</i>)}</span>
    </button>)}</div>
    {open && <TothyDetail record={open} onClose={() => { setOpen(null); setReload((n) => n + 1); }} />}
  </div>;
}
