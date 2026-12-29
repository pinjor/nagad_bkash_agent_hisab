import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { Reports } from './Reports';
import { TothyList } from './TothyList';

import { tx } from '@/i18n/current';
// রিপোর্ট with a হিসাব | তথ্য switch (ADR-0013). A focused report (from হোম) opens without it.

type Initial = { pocket?: string; kind?: string; range?: string };

export function ReportTabs({ initial }: { initial?: Initial }) {
  const [tab, setTab] = useState<'hisab' | 'tothy'>('hisab');
  if (initial?.pocket || initial?.kind) return <Reports initial={initial} />;
  return <div className="report-tabs-page">
    <div className="khata-tabs report-tabs" role="group" aria-label={tx('reports.051')}>
      <Button variant={tab === 'hisab' ? 'ledger' : 'outline'} size="touch" aria-pressed={tab === 'hisab'} onClick={() => setTab('hisab')}>{tx('reports.029')}</Button>
      <Button variant={tab === 'tothy' ? 'ledger' : 'outline'} size="touch" aria-pressed={tab === 'tothy'} onClick={() => setTab('tothy')}>{tx('reports.031')}</Button>
    </div>
    {tab === 'hisab' ? <Reports initial={initial} /> : <TothyList />}
  </div>;
}
