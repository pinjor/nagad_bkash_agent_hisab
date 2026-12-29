import { tx } from '@/i18n/current';
// তথ্য list helpers (BR-36): server records merged with the ones still in the outbox.

export interface InfoRecord {
  txn_id: string; date: string; created_at: number; txn_type: string; amount_paisa: number; pocket_id: string; status: string;
  phone: string; name: string; address: string; remarks: string; writer: string; photo_count: number; pending?: boolean;
}

const newest = (a: InfoRecord, b: InfoRecord) => b.created_at - a.created_at;

/** Pending rows first, then the server's; a row the server already has shows once, as the server's. */
export function mergeInfo(server: InfoRecord[], pending: InfoRecord[]): InfoRecord[] {
  const known = new Set(server.map((r) => r.txn_id));
  return [...pending.filter((r) => !known.has(r.txn_id)).sort(newest), ...[...server].sort(newest)];
}

export function rowBadges(record: InfoRecord, photosWaiting: Set<string>): string[] {
  const out: string[] = [];
  if (record.status === 'void') out.push(tx('reports.019'));
  if (record.pending) out.push(tx('reports.024'));
  if (photosWaiting.has(record.phone)) out.push(tx('reports.045'));
  return out;
}

export const infoKindLabel: Record<string, string> = { get CASH_IN() { return tx('entry.001'); }, get CASH_OUT() { return tx('entry.002'); }, get FLEXI() { return tx('pocket.FLEXI'); } };

/** The window the list asks the server for, by range chip (Asia/Dhaka). */
export function infoWindow(range: string, today: string) {
  const back = range === 'today' ? 0 : range === '7' ? 6 : range === 'all' ? 3650 : 29;
  const d = new Date(`${today}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() - back);
  return { from: d.toISOString().slice(0, 10), to: today };
}
