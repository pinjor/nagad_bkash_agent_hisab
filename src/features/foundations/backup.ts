import { db } from './db';
import { countPending } from './sync';

// The owner's backup file (ADR-0020, BR-41).
export const BACKUP_OFFLINE = 'ব্যাকআপ নিতে ইন্টারনেট লাগবে';
export const BACKUP_FAILED = 'ব্যাকআপ নেওয়া যায়নি';
export const BACKUP_DONE = 'ব্যাকআপ ফাইল তৈরি হয়েছে';
export const BACKUP_PENDING = 'এই ফোনের কিছু হিসাব এখনো পাঠানো হয়নি, সেগুলো এই ফাইলে নেই';
const WEEK = 7 * 86_400_000;

const stamp = (iso: string) => new Date(iso).toLocaleString('bn-BD', { timeZone: 'Asia/Dhaka', day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' });

/** The সেটিংস subtitle. */
export const backupNote = (last: string | null) => (last ? `শেষ ব্যাকআপ: ${stamp(last)}` : 'এখনো ব্যাকআপ নেওয়া হয়নি');

/** The home reminder: never taken, or more than 7 days ago. */
export function backupDue(last: string | null, now = new Date()): 'never' | 'old' | null {
  if (!last) return 'never';
  return now.getTime() - Date.parse(last) > WEEK ? 'old' : null;
}

/** Syncs, then saves GET /api/export through the browser. `at` is set when a file was saved. */
export async function downloadBackup(state: { online: boolean; syncNow: () => Promise<void> }): Promise<{ note: string; error: string; at?: string }> {
  if (!state.online) return { note: '', error: BACKUP_OFFLINE };
  try {
    await state.syncNow();
    const waiting = (await countPending()) > 0;
    const token = (await db.session.get('main'))?.token ?? '';
    const response = await fetch('/api/export', { headers: token ? { authorization: `Bearer ${token}` } : {}, credentials: 'include' });
    if (!response.ok) return { note: '', error: BACKUP_FAILED };
    const name = /filename="([^"]+)"/.exec(response.headers.get('content-disposition') ?? '')?.[1] ?? 'hisab-backup.xlsx';
    const url = URL.createObjectURL(await response.blob());
    const link = document.createElement('a');
    link.href = url;
    link.download = name;
    document.body.append(link);
    link.click();
    link.remove();
    setTimeout(() => URL.revokeObjectURL(url), 10_000);
    return { note: waiting ? BACKUP_PENDING : BACKUP_DONE, error: '', at: new Date().toISOString() };
  } catch {
    return { note: '', error: BACKUP_FAILED };
  }
}
