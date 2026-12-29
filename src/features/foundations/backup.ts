import { db } from './db';
import { countPending } from './sync';

import { currentLang, tx } from '@/i18n/current';
import { formatDate } from '@/i18n/formats';
// The owner's backup file (ADR-0020, BR-41).
export const BACKUP_OFFLINE = () => tx('core.001');
export const BACKUP_FAILED = () => tx('core.002');
export const BACKUP_DONE = () => tx('core.003');
export const BACKUP_PENDING = () => tx('core.004');
export const BACKUP_BAD_RANGE = () => tx('core.005');

/** সব সময়, ৭ দিন, ১ মাস or তারিখ বাছুন (ADR-0023). */
export type BackupChoice = 'all' | '7' | '30' | 'pick';
export type BackupRange = { from: string; to: string };

const daysBefore = (day: string, back: number) => {
  const d = new Date(`${day}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() - back);
  return d.toISOString().slice(0, 10);
};

/** Today in Dhaka, `YYYY-MM-DD`. */
export const dhakaToday = () => new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Dhaka' });

/** The period a choice asks for: null for all time, 'bad' for a picked start after its end or an empty end. */
export function backupWindow(choice: BackupChoice, today: string, pick?: BackupRange): BackupRange | null | 'bad' {
  if (choice === 'all') return null;
  if (choice === '7') return { from: daysBefore(today, 6), to: today };
  if (choice === '30') return { from: daysBefore(today, 29), to: today };
  if (!pick?.from || !pick.to || pick.from > pick.to) return 'bad';
  return { from: pick.from, to: pick.to };
}
const WEEK = 7 * 86_400_000;

const stamp = (iso: string) => formatDate(currentLang(), iso, 'stamp');

/** The সেটিংস subtitle. */
export const backupNote = (last: string | null) => (last ? tx('core.007', { p: stamp(last) }) : tx('core.006'));

/** The home reminder: never taken, or more than 7 days ago. */
export function backupDue(last: string | null, now = new Date()): 'never' | 'old' | null {
  if (!last) return 'never';
  return now.getTime() - Date.parse(last) > WEEK ? 'old' : null;
}

/** Syncs, then saves GET /api/export through the browser. `at` is set when an all-time file was saved (ADR-0023). */
export async function downloadBackup(state: { online: boolean; syncNow: () => Promise<void> }, range?: BackupRange | null): Promise<{ note: string; error: string; at?: string }> {
  if (!state.online) return { note: '', error: BACKUP_OFFLINE() };
  try {
    await state.syncNow();
    const waiting = (await countPending()) > 0;
    const token = (await db.session.get('main'))?.token ?? '';
    const path = range ? `/api/export?from=${range.from}&to=${range.to}` : '/api/export';
    const response = await fetch(path, { headers: token ? { authorization: `Bearer ${token}` } : {}, credentials: 'include' });
    if (!response.ok) return { note: '', error: BACKUP_FAILED() };
    const name = /filename="([^"]+)"/.exec(response.headers.get('content-disposition') ?? '')?.[1] ?? 'hisab-backup.xlsx';
    const url = URL.createObjectURL(await response.blob());
    const link = document.createElement('a');
    link.href = url;
    link.download = name;
    document.body.append(link);
    link.click();
    link.remove();
    setTimeout(() => URL.revokeObjectURL(url), 10_000);
    return { note: waiting ? BACKUP_PENDING() : BACKUP_DONE(), error: '', ...(range ? {} : { at: new Date().toISOString() }) };
  } catch {
    return { note: '', error: BACKUP_FAILED() };
  }
}
