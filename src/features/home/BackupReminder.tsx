import { useEffect, useState } from 'react';
import { Link } from '@tanstack/react-router';
import { DatabaseBackup } from 'lucide-react';
import { backupDue } from '../foundations/backup';
import { useHisab } from '../foundations/Provider';
import { api } from '../foundations/sync';

/** Home, owner only (ADR-0020): a nudge when the backup file was never taken or is over 7 days old. */
export function BackupReminder() {
  const { role, online } = useHisab();
  const [due, setDue] = useState<'never' | 'old' | null>(null);
  useEffect(() => {
    if (role !== 'admin' || !online) return;
    let live = true;
    api<{ last_export_at?: string | null }>('/api/me').then((me) => { if (live) setDue(backupDue(me.last_export_at ?? null)); }).catch(() => undefined);
    return () => { live = false; };
  }, [role, online]);
  if (role !== 'admin' || !due) return null;
  return <section className="backup-reminder" role="status">
    <DatabaseBackup />
    <p>{due === 'never' ? 'এখনো ডাটা ব্যাকআপ নেওয়া হয়নি' : '৭ দিনের বেশি ডাটা ব্যাকআপ নেওয়া হয়নি'}</p>
    <Link to="/settings">ব্যাকআপ নিন</Link>
  </section>;
}
