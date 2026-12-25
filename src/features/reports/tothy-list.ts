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
  if (record.status === 'void') out.push('বাতিল');
  if (record.pending) out.push('ফোনে আছে');
  if (photosWaiting.has(record.phone)) out.push('ছবি পাঠানো বাকি');
  return out;
}

export const infoKindLabel: Record<string, string> = { CASH_IN: 'টাকা ঢুকেছে', CASH_OUT: 'টাকা বের হয়েছে', FLEXI: 'ফ্লেক্সিলোড' };

/** The window the list asks the server for, by range chip (Asia/Dhaka). */
export function infoWindow(range: string, today: string) {
  const back = range === 'today' ? 0 : range === '7' ? 6 : range === 'all' ? 3650 : 29;
  const d = new Date(`${today}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() - back);
  return { from: d.toISOString().slice(0, 10), to: today };
}
