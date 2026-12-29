import { useRef, useState } from 'react';
import { ArrowDownLeft, ArrowUpRight, Plus, ArrowRight, HandCoins, LockKeyhole, Check, Undo2, Pencil, ChevronDown } from 'lucide-react';
import { Link } from '@tanstack/react-router';
import { Button } from '@/components/ui/button';
import { useHisab } from '../foundations/Provider';
import { seedPockets } from '../foundations/db';
import { taka } from '../foundations/money';
import { OpeningWizard } from '../foundations/OpeningWizard';
import { PocketMark } from '../foundations/PocketMark';
import { undoOpening } from '../foundations/sync';
import { UNDO_MS } from '../foundations/security';
import { BackupReminder } from './BackupReminder';
import { currentLang, tx } from '@/i18n/current';
import { pocketName } from '@/i18n/formats';
export function Home() {
  const { settings, totals, hidden, ready, role, configured, today, lendOpen, borrowOpen, pending, syncNow } = useHisab(); const [wizard, setWizard] = useState(false);
  const [undo, setUndo] = useState<string | null>(null); const [error, setError] = useState('');
  const [peek, setPeek] = useState(false); const [showMoney, setShowMoney] = useState(false); const [pocketsOpen, setPocketsOpen] = useState(false); const wait = useRef(0);
  const total = Object.values(totals).reduce((a,b) => a+b, 0); const money = (amount: number) => hidden ? '৳ ••••' : taka(amount, settings?.digits);
  const canOpen = role === 'admin' && !configured;
  const staff = role === 'employee';
  const saved = (id: string) => { setWizard(false); setUndo(id); void syncNow(); setTimeout(() => setUndo(current => current === id ? null : current), UNDO_MS); };
  const revealBalance = () => {
    window.clearTimeout(wait.current);
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) { setPeek((open) => !open); setShowMoney((open) => !open); return; }
    if (peek) { setShowMoney(false); setPeek(false); return; }
    setPeek(true);
    wait.current = window.setTimeout(() => setShowMoney(true), 460);
  };
  return <>
    {staff && <section className="balance-banner"><div className="banner-right"><Button variant="ledger" size="touch" className="hero-add" asChild><Link to="/entry"><Plus />{tx('shell.013')}</Link></Button></div></section>}
    {!staff && <section className="home-hero"><div className="home-hero-top"><button type="button" className={`balance-peek${peek ? ' go' : ''}`} aria-pressed={showMoney} onClick={revealBalance}><span className="balance-peek-mark" aria-hidden>৳</span><span className="balance-peek-text">{showMoney ? money(total) : tx('home.005')}</span><span className="balance-peek-sizer" aria-hidden>{tx('home.005')}</span></button><Button variant="ledger" size="touch" className="hero-add" asChild><Link to="/entry"><Plus />{tx('shell.013')}</Link></Button></div><div className="home-sheet"><h2>{tx('home.004')}</h2><div className="pocket-circles">{seedPockets.slice(0, 4).map((p) => <Link key={p.id} to="/reports" search={{ pocket: p.id, kind: '', range: 'all' }} className={`pocket-circle ${p.color}`}><span className="pocket-bubble"><PocketMark id={p.id} /></span><span className="pocket-name">{pocketName(currentLang(), p.id, p.name_bn)}</span><strong>{money(totals[p.id] ?? 0)}</strong></Link>)}</div><div className={`pocket-fold${pocketsOpen ? ' open' : ''}`} aria-hidden={!pocketsOpen}><div className="pocket-circles">{seedPockets.slice(4).map((p) => <Link key={p.id} to="/reports" search={{ pocket: p.id, kind: '', range: 'all' }} className={`pocket-circle ${p.color}`}><span className="pocket-bubble"><PocketMark id={p.id} /></span><span className="pocket-name">{pocketName(currentLang(), p.id, p.name_bn)}</span><strong>{money(totals[p.id] ?? 0)}</strong></Link>)}<Link to="/reports" search={{ pocket: '', kind: 'LEND', range: 'all' }} className="pocket-circle gave"><span className="pocket-bubble"><HandCoins /></span><span className="pocket-name">{tx('home.006')}</span><strong className="money-gave">{money(lendOpen)}</strong></Link><Link to="/reports" search={{ pocket: '', kind: 'BORROW', range: 'all' }} className="pocket-circle took"><span className="pocket-bubble"><LockKeyhole /></span><span className="pocket-name">{tx('home.007')}</span><strong className="money-took">{money(borrowOpen)}</strong></Link></div></div><button type="button" className="pocket-more" aria-expanded={pocketsOpen} onClick={() => setPocketsOpen((open) => !open)}>{pocketsOpen ? tx('home.021') : tx('home.022')}<ChevronDown /></button></div></section>}
    <BackupReminder />
    {!staff && <section className="today-band"><h2>{tx('home.009')}</h2><div><strong>{money(today.sale_paisa)}</strong><span><ArrowDownLeft />{tx('home.012')}</span></div><div><strong>{money(today.cash_out_paisa)}</strong><span><ArrowUpRight />{tx('home.013')}</span></div><Link to="/reports" search={{ pocket: '', kind: 'LEND', range: 'today' }}><strong className="money-gave">{money(today.lend_paisa)}</strong><span><HandCoins />{tx('home.014')}</span></Link><Link to="/reports" search={{ pocket: '', kind: 'BORROW', range: 'today' }}><strong className="money-took">{money(today.borrow_paisa)}</strong><span><LockKeyhole />{tx('home.015')}</span></Link></section>}
    {!staff && <section className="recent-section"><div className="section-heading"><h2>{tx('home.023')}</h2>{pending ? <span><span className="connection-dot" />{tx('home.018', { p: pending })}</span> : null}</div><div className="empty-ledger"><div><h3>{configured ? tx('home.025') : tx('home.016')}</h3><p>{pending ? tx('home.019') : configured ? tx('home.026') : tx('home.017')}</p>{canOpen && <Button variant="ledger" size="touch" onClick={() => setWizard(true)}><Pencil />{tx('shell.053')}<ArrowRight /></Button>}</div></div></section>}
    {wizard && ready && canOpen && <OpeningWizard onClose={() => setWizard(false)} onSaved={saved} />}
    {undo && role === 'admin' && <div className="undo-toast" role="status"><Check /><span>{tx('home.020')}</span><Button variant="ghost" size="touch" onClick={async () => { try { await undoOpening(undo); setUndo(null); setWizard(true); await syncNow(); } catch { setError(tx('home.008')); } }}><Undo2 />{tx('home.027')}</Button></div>}
    {error && <p className="form-error" role="alert">{error}</p>}
  </>;
}
