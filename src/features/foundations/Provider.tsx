import { createContext, useContext, useEffect, useRef, useState, type ReactNode } from 'react';
import { useLiveQuery } from 'dexie-react-hooks';
import { db, initialize, type CachedLoan, type CachedPerson, type LedgerCache, type Settings } from './db';
import { Login } from './Login';
import { registerOffline } from './pwa';
import { countPending, syncPending, api, refreshRole, epochChanged, wipeLocal, type HomeBalances, type Today } from './sync';
import { mergeLedger } from './ledger-view';
import { applyTheme, prefersDark, resolveTheme, watchSystemTheme } from './theme';
import { htmlLang } from './lang';
import { langOf } from '@/i18n/text';
import { LangRoot, tx } from '@/i18n/current';
import { STORED } from '@/i18n/stored';

interface AppState { settings?: Settings; ready: boolean; totals: Record<string, number>; hidden: boolean; setHidden: (value: boolean) => void; lock: () => void; storage: string; online: boolean; error: string; serverOk: boolean; speak: (text: string) => void; role: 'admin' | 'employee' | null; userName: string; pending: number; configured: boolean; today: Today; lendOpen: number; borrowOpen: number; lendCount: number; borrowCount: number; syncNow: () => Promise<void>; authed: boolean; shopName: string }
const AppContext = createContext<AppState | null>(null);
export function useHisab() { const state = useContext(AppContext); if (!state) throw new Error('Missing Hisab provider'); return state; }
export function HisabProvider({ children }: { children: ReactNode }) {
  const [ready, setReady] = useState(false); const [error, setError] = useState('');
  const [hidden, setHidden] = useState(false);
  const [storage, setStorage] = useState(tx('shell.064')); const [online, setOnline] = useState(true); const [serverOk, setServerOk] = useState(true);
  const [server, setServer] = useState<{ balances: HomeBalances; today: Today } | null>(null);
  const [pending, setPending] = useState(0);
  const data = useLiveQuery(async () => ready ? { settings: await db.settings.get('main'), pockets: await db.pockets.toArray(), txns: await db.transactions.toArray(), legs: await db.txn_legs.toArray(), loans: await db.loans.toArray(), events: await db.loan_events.toArray(), session: await db.session.get('main') } : undefined, [ready]);
  const held = useRef(data);
  if (data) held.current = data;
  const gate = data ?? held.current;
  const refresh = async () => {
    const [balancesBody, todayBody] = await Promise.all([api<HomeBalances>('/api/balances'), api<Today>('/api/today'), refreshRole()]);
    let previous = (await db.settings.get('main'))?.cache;
    // The shop was reset since this device last looked (ADR-0024): drop everything it holds from before.
    if (epochChanged(previous?.data_epoch, balancesBody.data_epoch)) { await wipeLocal(); previous = undefined; setPending(await countPending()); }
    let people: CachedPerson[] = previous?.people ?? [];
    let loans: CachedLoan[] = previous?.loans ?? [];
    try {
      [people, loans] = await Promise.all([api<CachedPerson[]>('/api/people'), api<CachedLoan[]>('/api/loans')]);
    } catch { /* phone keeps the last khata copy */ }
    const cache: LedgerCache = { pockets: balancesBody.pockets, today: todayBody, lend_open: balancesBody.lend_open, borrow_open: balancesBody.borrow_open, lend_count: balancesBody.lend_count, borrow_count: balancesBody.borrow_count, configured: balancesBody.configured, people, loans, ...(typeof balancesBody.data_epoch === 'number' ? { data_epoch: balancesBody.data_epoch } : {}) };
    setServer({ balances: balancesBody, today: todayBody });
    await db.settings.update('main', { cache, ...(balancesBody.configured ? { configured: true } : {}) });
  };
  const syncNow = async () => {
    const left = async () => { const count = await countPending(); setPending(count); return count; };
    if (!navigator.onLine) { await left(); setServerOk(false); return; }
    try {
      const result = await syncPending();
      setPending(result.pending);
      if ((await db.session.get('main'))?.token) await refresh();
      setServerOk(true);
    } catch {
      await left();
      setServerOk(false);
    }
  };
  useEffect(() => {
    initialize().then(async () => { const s = await db.settings.get('main'); setHidden(s?.privacy_default ?? false); setPending(await countPending()); setReady(true); }).catch(() => setError(tx('shell.065')));
    const connected = () => setOnline(navigator.onLine); connected();
    window.addEventListener('online', connected); window.addEventListener('offline', connected);
    if (navigator.storage?.persist) navigator.storage.persist().then(ok => setStorage(ok ? tx('shell.066') : tx('shell.067'))).catch(() => setStorage(tx('shell.068')));
    else setStorage(tx('shell.069'));
    void registerOffline();
    return () => { window.removeEventListener('online', connected); window.removeEventListener('offline', connected); };
  }, []);
  // থিম (ADR-0025): follow the saved choice, and the phone itself while সিস্টেম is chosen.
  const themeChoice = data?.settings?.theme;
  useEffect(() => {
    if (!ready) return;
    applyTheme(resolveTheme(themeChoice, prefersDark()));
    if (themeChoice !== 'system') return;
    return watchSystemTheme((dark) => applyTheme(dark ? 'dark' : 'light'));
  }, [ready, themeChoice]);
  // ভাষা (ADR-0026): the page's language for screen readers and the browser.
  const pageLang = htmlLang(langOf(data?.settings ?? {}));
  useEffect(() => { document.documentElement.lang = pageLang; }, [pageLang]);
  useEffect(() => {
    const session = data?.session;
    if (!ready || !session?.name) return;
    void db.settings.update('main', { shop_name: session.shop_name, shop_id: session.shop_id, updated_at: Date.now(), ...(session.role === 'admin' ? { owner_name: session.name } : {}) });
  }, [ready, data?.session?.name, data?.session?.shop_name, data?.session?.shop_id, data?.session?.role]);
  useEffect(() => {
    if (!ready || !online || !data?.session) return;
    void syncNow();
    const timer = setInterval(() => { if (navigator.onLine) void syncNow(); }, 15000);
    return () => clearInterval(timer);
  }, [ready, online, data?.session?.token, data?.session?.pending]);
  const speak = (text: string) => {
    if (!data?.settings?.voice_on || !('speechSynthesis' in window)) return;
    const voice = window.speechSynthesis.getVoices().find(v => v.lang.startsWith('bn'));
    if (!voice) { setError(tx('shell.070')); setTimeout(() => setError(''), 4000); return; }
    window.speechSynthesis.cancel(); const utterance = new SpeechSynthesisUtterance(text); utterance.voice = voice; utterance.lang = 'bn-BD'; utterance.rate = .9; window.speechSynthesis.speak(utterance);
  };
  const baseline = online && server ? { pockets: server.balances.pockets, today: server.today, lend_open: server.balances.lend_open, borrow_open: server.balances.borrow_open, lend_count: server.balances.lend_count, borrow_count: server.balances.borrow_count, configured: server.balances.configured, people: gate?.settings?.cache?.people ?? [], loans: gate?.settings?.cache?.loans ?? [] } : gate?.settings?.cache;
  const view = mergeLedger(baseline, { pockets: gate?.pockets ?? [], transactions: gate?.txns ?? [], legs: gate?.legs ?? [], loans: gate?.loans ?? [], events: gate?.events ?? [] });
  const value: AppState = { settings: gate?.settings, ready, totals: view.totals, hidden, setHidden, lock: () => undefined, storage, online, error, serverOk, speak, role: gate?.session?.role ?? null, userName: gate?.session?.name ?? '', pending, configured: view.configured || Boolean(gate?.settings?.configured), today: view.today, lendOpen: view.lendOpen, borrowOpen: view.borrowOpen, lendCount: view.lendCount, borrowCount: view.borrowCount, syncNow, authed: Boolean(gate?.session), shopName: gate?.session?.shop_name || gate?.settings?.shop_name || STORED.shopDefault };
  return <AppContext.Provider value={value}>
    <LangRoot lang={langOf(data?.settings ?? {})}>{!ready || !gate ? null : !gate.session ? <Login online={online} /> : children}</LangRoot>
    {error && <div className="status-toast" role="status">{error}</div>}
  </AppContext.Provider>;
}
