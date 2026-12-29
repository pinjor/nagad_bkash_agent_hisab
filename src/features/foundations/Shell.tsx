import { createContext, useCallback, useContext, useEffect, useRef, useState, type ReactNode } from 'react';
import { Link, useLocation } from '@tanstack/react-router';
import { BookOpen, ChevronLeft, House, IdCard, Plus, Users, ChartNoAxesCombined, Settings, ShieldCheck, Download, Check, RefreshCw } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { useHisab } from './Provider';
import { signOut } from './sync';
import { currentLang, tx } from '@/i18n/current';
import { storedText } from '@/i18n/formats';
import { STORED } from '@/i18n/stored';
export const mobileItems = [{ to: '/', get label() { return tx('nav.home'); }, icon: House }, { to: '/entry', get label() { return tx('shell.013'); }, icon: Plus }, { to: '/people', get label() { return tx('shell.012'); }, icon: Users }, { to: '/reports', get label() { return tx('shell.014'); }, icon: ChartNoAxesCombined }, { to: '/settings', get label() { return tx('shell.015'); }, icon: Settings }] as const;
// Desktop sidebar: তথ্য + sits right after নতুন হিসাব (ADR-0013); the phone bottom bar keeps its five items.
export const sidebarItems = [mobileItems[0], mobileItems[1], { to: '/info', get label() { return tx('shell.072'); }, icon: IdCard }, ...mobileItems.slice(2)] as const;
const pageTitle = (): Record<string, string> => ({ '/': tx('shell.026'), '/entry': tx('shell.013'), '/info': tx('shell.072'), '/people': tx('shell.012'), '/reports': tx('shell.014'), '/settings': tx('shell.015'), '/employees': tx('shell.027') });
const pageNote = (): Record<string, string> => ({ '/': tx('shell.028'), '/entry': tx('shell.029'), '/info': tx('shell.073'), '/people': tx('shell.030'), '/reports': tx('shell.031'), '/settings': tx('shell.032'), '/employees': tx('shell.033') });
const TitleContext = createContext<(value: string) => void>(() => {});
const BackContext = createContext<(handler: (() => void) | null) => void>(() => {});
export function usePageTitle(title: string) {
  const setTitle = useContext(TitleContext);
  useEffect(() => { setTitle(title); return () => setTitle(''); }, [setTitle, title]);
}
export function usePageBack(active: boolean, onBack: () => void) {
  const setBack = useContext(BackContext);
  const saved = useRef(onBack);
  saved.current = onBack;
  useEffect(() => {
    if (!active) { setBack(null); return; }
    setBack(() => saved.current());
    return () => setBack(null);
  }, [setBack, active]);
}
export function Shell({ children }: { children: ReactNode }) {
  const { online, role, pending, serverOk, userName } = useHisab(); const shownName = storedText(currentLang(), userName); const path = useLocation().pathname;
  const [menu, setMenu] = useState(false);
  const [back, setBackState] = useState<(() => void) | null>(null);
  const setPageBack = useCallback((handler: (() => void) | null) => { setBackState(() => handler); }, []);
  const [detail, setDetail] = useState('');
  const [install, setInstall] = useState<(Event & { prompt: () => Promise<void>; userChoice: Promise<{ outcome: string }> }) | null>(null);
  const [update, setUpdate] = useState(false);
  useEffect(() => {
    const handler = (e: Event) => { e.preventDefault(); setInstall(e as Event & { prompt: () => Promise<void>; userChoice: Promise<{ outcome: string }> }); };
    const refresh = () => setUpdate(true);
    window.addEventListener('beforeinstallprompt', handler); window.addEventListener('hisab:update', refresh);
    return () => { window.removeEventListener('beforeinstallprompt', handler); window.removeEventListener('hisab:update', refresh); };
  }, []);
  const title = detail || (role === 'employee' && path === '/reports' ? tx('shell.034') : pageTitle()[path]) || tx('shell.005');
  const note = detail ? tx('shell.035') : (role === 'employee' && path === '/' ? tx('shell.037') : role === 'employee' && path === '/reports' ? tx('shell.038') : pageNote()[path]) || tx('shell.036');
  const link = !online ? (pending ? tx('shell.074', { p: pending }) : tx('shell.041')) : !serverOk ? (pending ? tx('shell.039', { p: pending }) : tx('shell.018')) : pending ? tx('shell.039', { p: pending }) : '';
  return <TitleContext.Provider value={setDetail}><BackContext.Provider value={setPageBack}><div className="app-shell">
    <aside className="desktop-sidebar"><Link to="/" className="brand"><span className="brand-mark"><BookOpen /></span><span>{tx('shell.005')}<small>{tx('shell.036')}</small></span></Link>
      <nav aria-label={tx('shell.075')}>{sidebarItems.map(item => <Button key={item.to} variant="nav" size="touch" asChild><Link to={item.to} className={path === item.to ? 'active' : ''}><item.icon /><span>{item.label}</span>{path === item.to && <span className="nav-dot" />}</Link></Button>)}</nav>
      <div className="sidebar-foot"><ShieldCheck /><span>{tx('shell.076')}<small>{tx('shell.077')}</small></span></div>
    </aside>
    <div className="main-shell"><header className="topbar">{back && <button type="button" className="header-back" aria-label={tx('core.022')} onClick={back}><ChevronLeft /></button>}<h1 className="shop-title"><span>{title}</span><small className={link ? (online ? 'link-wait' : 'link-offline') : ''}>{note}{link ? ` · ${link}` : ''}</small></h1>
      <div className="header-actions" onPointerDown={(event) => event.stopPropagation()}>
        <button type="button" className="name-chip" aria-expanded={menu} onClick={() => setMenu((open) => !open)}><span className="balance-face" aria-hidden>{storedText(currentLang(), userName || STORED.ownerDefault).slice(0, 1)}</span><span>{shownName || tx('shell.078')}</span></button>
        {menu && <div className="signout-pop" role="menu"><button type="button" onClick={() => void signOut()}>{tx('shell.079')}</button></div>}
      </div>
    </header>
    {install && <div className="app-notice"><Download /><span>{tx('shell.080')}</span><Button variant="outline" size="touch" onClick={async () => { await install.prompt(); await install.userChoice; setInstall(null); }}><Download />{tx('shell.081')}</Button></div>}
    {update && <div className="app-notice"><RefreshCw /><span>{tx('core.024')}</span><Button variant="outline" size="touch" onClick={() => window.location.reload()}><Check />{tx('core.023')}</Button></div>}
    <main className="page-content">{children}</main><footer className="desktop-footer"><ShieldCheck />{tx('shell.082')}<span>{tx('shell.005')}</span></footer>
    </div>
    <nav className="mobile-nav" aria-label={tx('shell.075')}>{mobileItems.map(item => <Button key={item.to} variant="nav" size="touch" asChild><Link to={item.to} className={path === item.to ? 'active' : ''}><item.icon /><span>{item.label}</span></Link></Button>)}</nav>
  </div></BackContext.Provider></TitleContext.Provider>;
}
