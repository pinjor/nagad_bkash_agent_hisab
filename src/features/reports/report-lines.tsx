import { seedPockets } from '../foundations/db';
import { PocketMark } from '../foundations/PocketMark';
import { taka } from '../foundations/money';

/** One রিপোর্ট line. `status` and `edited` come with `voided=1` (ADR-0017); a বাতিল line never counts. */
export interface Line { id: string; txn_type: string; amount_paisa: number; created_at: string; actor: string; pocket_id: string; phone?: string; party?: string; pending?: boolean; status?: 'active' | 'void'; edited?: boolean }
export type Digits = Parameters<typeof taka>[1];

export const kindLabel: Record<string, string> = { CASH_IN: 'টাকা ঢুকেছে', CASH_OUT: 'টাকা বের হয়েছে', FLEXI: 'ফ্লেক্সিলোড', LEND: 'ধার দিয়েছি', BORROW: 'ধার নিয়েছি', REPAY_IN: 'ফেরত পেয়েছি', REPAY_OUT: 'ফেরত দিয়েছি' };
export const pocketName: Record<string, string> = Object.fromEntries(seedPockets.map((pocket) => [pocket.id, pocket.name_bn]));
export const dharTypes = new Set(['LEND', 'BORROW', 'REPAY_IN', 'REPAY_OUT']);
/** Entries the owner may change from রিপোর্ট; loans are changed in খাতা. */
export const editableTypes = new Set(['CASH_IN', 'CASH_OUT', 'FLEXI']);

export const counted = (line: Line) => line.status !== 'void';
export function stamp(value: string) {
  return new Date(value).toLocaleTimeString('bn-BD', { timeZone: 'Asia/Dhaka', hour: 'numeric', minute: '2-digit' });
}
export function wrote(name?: string) {
  const clean = (name ?? '').trim();
  return clean || 'কে লিখেছে জানা নেই';
}
function chipClass(type: string) {
  if (type === 'LEND') return 'lend';
  if (type === 'BORROW') return 'borrow';
  if (type === 'REPAY_IN' || type === 'CASH_IN') return 'repay-in';
  if (type === 'FLEXI') return 'flexi';
  return 'repay-out';
}
export function lineTitle(line: Pick<Line, 'txn_type' | 'pocket_id' | 'phone' | 'party'>) {
  if (dharTypes.has(line.txn_type) || line.pocket_id === 'PHARMA' || line.pocket_id === 'MOBILE') return (line.party ?? '').trim() || 'নাম নেই';
  return (line.phone ?? '').trim() || 'ফোন নেই';
}

export function LineCard({ line, digits }: { line: Line; digits: Digits }) {
  return <>
    <header><strong>{lineTitle(line)}</strong><span className={`loan-way ${chipClass(line.txn_type)}`}>{kindLabel[line.txn_type] ?? line.txn_type}</span></header>
    <p className="loan-left"><strong>{taka(line.amount_paisa, digits)}</strong>{!counted(line) && <span className="line-mark void">বাতিল</span>}{counted(line) && line.edited && <span className="line-mark">এডিট হয়েছে</span>}</p>
    <p className="hisab-meta"><PocketMark id={line.pocket_id} />{pocketName[line.pocket_id] ?? 'পকেট'} · {stamp(line.created_at)}{line.pending ? ' · ফোনে আছে' : ''}</p>
    <p className="hisab-writer">লিখেছে {wrote(line.actor)}</p>
  </>;
}

/** The day's cards. With `onOpen` (owner only) a server line opens its detail; pending lines don't. */
export function HisabCards({ items, digits, onOpen }: { items: Line[]; digits: Digits; onOpen?: ((line: Line) => void) | undefined }) {
  if (!items.length) return null;
  return <div className="hisab-cards">{items.map((line) => <article className={`hisab-card${counted(line) ? '' : ' void'}`} key={line.id}>
    <LineCard line={line} digits={digits} />
    {onOpen && !line.pending && <button type="button" className="hisab-open" aria-label={`${lineTitle(line)} বিস্তারিত`} onClick={() => onOpen(line)} />}
  </article>)}</div>;
}
