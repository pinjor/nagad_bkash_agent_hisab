import { Link } from '@tanstack/react-router';
import { House, type LucideIcon } from 'lucide-react';
import { Button } from '@/components/ui/button';
import book from '@/assets/empty-khata.png';
import { tx } from '@/i18n/current';
export function FuturePage({ title, phase, icon: Icon }: { title: string; phase: string; icon: LucideIcon }) {
  return <><div className="page-heading"><div><span className="eyebrow">{tx('shell.005')}</span><h1><Icon />{title}</h1></div></div><section className="future-empty"><img src={book} width={220} height={220} alt={tx('shell.044')} /><h2>{phase} {tx('shell.045')}</h2><p>{tx('shell.046')}</p><Button variant="ledger" size="touch" asChild><Link to="/"><House />{tx('shell.047')}</Link></Button></section></>;
}
