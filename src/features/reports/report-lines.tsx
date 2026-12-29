import { seedPockets } from '../foundations/db';
import { PocketMark } from '../foundations/PocketMark';
import { taka } from '../foundations/money';

import { currentLang, tx } from '@/i18n/current';
import { formatDate } from '@/i18n/formats';
import { pocketLabel } from '../foundations/pocket-label';
/** One রিপোর্ট line. `status` and `edited` come with `voided=1` (ADR-0017); a বাতিল line never counts. */
export interface Line { id: string; txn_type: string; amount_paisa: number; created_at: string; actor: string; pocket_id: string; phone?: string; party?: string; pending?: boolean; status?: 'active' | 'void'; edited?: boolean }
export type Digits = Parameters<typeof taka>[1];

export const kindLabel: Record<string, string> = { get CASH_IN() { return tx('entry.001'); }, get CASH_OUT() { return tx('entry.002'); }, get FLEXI() { return tx('pocket.FLEXI'); }, get LEND() { return tx('home.006'); }, get BORROW() { return tx('home.007'); }, get REPAY_IN() { return tx('khata.020'); }, get REPAY_OUT() { return tx('khata.021'); } };
export const pocketName: Record<string, string> = Object.defineProperties({}, Object.fromEntries(seedPockets.map((pocket) => [pocket.id, { get: () => pocketLabel(pocket.id), enumerable: true }])));
export const dharTypes = new Set(['LEND', 'BORROW', 'REPAY_IN', 'REPAY_OUT']);
/** Entries the owner may change from রিপোর্ট; loans are changed in খাতা. */
export const editableTypes = new Set(['CASH_IN', 'CASH_OUT', 'FLEXI']);

export const counted = (line: Line) => line.status !== 'void';
export function stamp(value: string) {
  return formatDate(currentLang(), value, 'time');
}
export function wrote(name?: string) {
  const clean = (name ?? '').trim();
  return clean || tx('khata.043');
}
function chipClass(type: string) {
  if (type === 'LEND') return 'lend';
  if (type === 'BORROW') return 'borrow';
  if (type === 'REPAY_IN' || type === 'CASH_IN') return 'repay-in';
  if (type === 'FLEXI') return 'flexi';
  return 'repay-out';
}
export function lineTitle(line: Pick<Line, 'txn_type' | 'pocket_id' | 'phone' | 'party'>) {
  if (dharTypes.has(line.txn_type) || line.pocket_id === 'PHARMA' || line.pocket_id === 'MOBILE') return (line.party ?? '').trim() || tx('khata.002');
  return (line.phone ?? '').trim() || tx('khata.007');
}

export function LineCard({ line, digits }: { line: Line; digits: Digits }) {
  return <>
    <header><strong>{lineTitle(line)}</strong><span className={`loan-way ${chipClass(line.txn_type)}`}>{kindLabel[line.txn_type] ?? line.txn_type}</span></header>
    <p className="loan-left"><strong>{taka(line.amount_paisa, digits)}</strong>{!counted(line) && <span className="line-mark void">{tx('reports.019')}</span>}{counted(line) && line.edited && <span className="line-mark">{tx('reports.020')}</span>}</p>
    <p className="hisab-meta"><PocketMark id={line.pocket_id} />{pocketName[line.pocket_id] ?? tx('home.011')} · {stamp(line.created_at)}{line.pending ? ` · ${tx('reports.024')}` : ''}</p>
    <p className="hisab-writer">{tx('reports.018', { p: wrote(line.actor) })}</p>
  </>;
}

/** The day's cards. With `onOpen` (owner only) a server line opens its detail; pending lines don't. */
export function HisabCards({ items, digits, onOpen }: { items: Line[]; digits: Digits; onOpen?: ((line: Line) => void) | undefined }) {
  if (!items.length) return null;
  return <div className="hisab-cards">{items.map((line) => <article className={`hisab-card${counted(line) ? '' : ' void'}`} key={line.id}>
    <LineCard line={line} digits={digits} />
    {onOpen && !line.pending && <button type="button" className="hisab-open" aria-label={tx('reports.061', { p: lineTitle(line) })} onClick={() => onOpen(line)} />}
  </article>)}</div>;
}
