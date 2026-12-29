import { useEffect, useState } from 'react';
import { Link } from '@tanstack/react-router';
import { DatabaseBackup } from 'lucide-react';
import { backupDue } from '../foundations/backup';
import { useHisab } from '../foundations/Provider';
import { api } from '../foundations/sync';

import { tx } from '@/i18n/current';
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
    <p>{due === 'never' ? tx('home.001') : tx('home.002')}</p>
    <Link to="/settings">{tx('home.003')}</Link>
  </section>;
}
