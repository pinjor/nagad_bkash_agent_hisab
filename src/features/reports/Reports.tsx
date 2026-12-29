import { useEffect, useState } from 'react';
import { useLiveQuery } from 'dexie-react-hooks';
import { useNavigate } from '@tanstack/react-router';
import { ChevronRight, Search, SlidersHorizontal, X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { db, seedPockets } from '../foundations/db';
import { matchesQuery, number, taka } from '../foundations/money';
import { api } from '../foundations/sync';
import { useHisab } from '../foundations/Provider';
import { PocketMark } from '../foundations/PocketMark';
import { usePageBack } from '../foundations/Shell';
import { counted, HisabCards, kindLabel, pocketName, stamp, wrote, type Line } from './report-lines';
import { LineDetail } from './LineDetail';

import { currentLang, tx } from '@/i18n/current';
import { formatDate } from '@/i18n/formats';
import { pocketLabel } from '../foundations/pocket-label';
/** রিপোর্ট opens on আজ (ADR-0015); সব মুছুন goes back to it. */
const defaultRange = 'today';
const ranges = [{ id: 'today', get label() { return tx('khata.027'); } }, { id: '7', get label() { return tx('khata.028'); } }, { id: '30', get label() { return tx('khata.029'); } }, { id: 'all', get label() { return tx('khata.026'); } }] as const;
const kinds = [{ id: '', get label() { return tx('reports.023'); } }, { id: 'CASH_IN', get label() { return tx('entry.001'); } }, { id: 'CASH_OUT', get label() { return tx('entry.002'); } }, { id: 'FLEXI', get label() { return tx('pocket.FLEXI'); } }, { id: 'LEND', get label() { return tx('home.006'); } }, { id: 'BORROW', get label() { return tx('home.007'); } }, { id: 'REPAY', get label() { return tx('khata.003'); } }] as const;

interface Day { date: string; lines: Line[] }

function dhakaToday() {
  return new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Dhaka' });
}
function shiftDate(iso: string, days: number) {
  const [year, month, day] = iso.split('-').map(Number);
  const date = new Date(Date.UTC(year, month - 1, day));
  date.setUTCDate(date.getUTCDate() - days);
  return date.toISOString().slice(0, 10);
}
function inRange(date: string, range: string, from = '', to = '') {
  if (from || to) return (!from || date >= from) && (!to || date <= to);
  if (range === 'all' || range === 'custom') return !from && !to;
  const back = range === 'today' ? 0 : range === '30' ? 29 : 6;
  return date >= shiftDate(dhakaToday(), back) && date <= dhakaToday();
}
function matchesKind(type: string, kind: string) {
  if (!kind) return true;
  if (kind === 'REPAY') return type === 'REPAY_IN' || type === 'REPAY_OUT';
  return type === kind;
}
function dayTitle(date: string) {
  return formatDate(currentLang(), date, 'longDate');
}
function sum(lines: Line[], type: string) {
  return lines.filter((line) => line.txn_type === type).reduce((total, line) => total + line.amount_paisa, 0);
}

export function dharPaisa(items: { txn_type: string; amount_paisa: number }[]) {
  const of = (type: string) => items.filter((line) => line.txn_type === type).reduce((total, line) => total + line.amount_paisa, 0);
  return { given: of('LEND') - of('REPAY_IN'), taken: of('BORROW') - of('REPAY_OUT'), backIn: of('REPAY_IN'), backOut: of('REPAY_OUT') };
}

export function Reports({ initial }: { initial?: { pocket?: string; kind?: string; range?: string } }) {
  const { settings, online, role } = useHisab();
  const historyOnly = role === 'employee';
  const startRange = initial?.range === 'today' || initial?.range === '7' || initial?.range === '30' || initial?.range === 'all' ? initial.range : defaultRange;
  const [range, setRange] = useState<string>(startRange);
  const [fromDay, setFromDay] = useState('');
  const [toDay, setToDay] = useState('');
  const [kind, setKind] = useState(initial?.kind ?? '');
  const [pocket, setPocket] = useState(initial?.pocket ?? '');
  const focused = Boolean(initial?.pocket || initial?.kind);
  useEffect(() => {
    setPocket(initial?.pocket ?? '');
    setKind(initial?.kind ?? '');
    setRange(initial?.range === 'today' || initial?.range === '7' || initial?.range === '30' || initial?.range === 'all' ? initial.range : defaultRange);
  }, [initial?.pocket, initial?.kind, initial?.range]);
  const [open, setOpen] = useState(false);
  const [finding, setFinding] = useState(false);
  const [find, setFind] = useState('');
  const [openDate, setOpenDate] = useState('');
  const [dayStat, setDayStat] = useState('');
  const [server, setServer] = useState<Day[]>([]);
  const [error, setError] = useState('');
  const [detail, setDetail] = useState<Line | null>(null);
  const [version, setVersion] = useState(0);
  const local = useLiveQuery(async () => {
    const txns = await db.transactions.filter((txn) => txn.status === 'active' && txn.txn_type !== 'OPENING').toArray();
    const legs = await db.txn_legs.toArray();
    return txns.map((txn) => {
      const own = legs.filter((leg) => leg.txn_id === txn.id);
      const from = own.find((leg) => leg.amount_paisa < 0) ?? own[0];
      return { id: txn.id, txn_type: txn.txn_type, amount_paisa: txn.amount_paisa, date: txn.date, created_at: new Date(txn.created_at).toISOString(), actor: txn.writer ?? '', party: txn.party ?? '', pocket_id: from?.pocket_id ?? '', phone: txn.phone ?? '', pending: true } satisfies Line & { date: string };
    });
  }, []);
  useEffect(() => {
    if (!online) return;
    const query = new URLSearchParams({ range, kind, pocket, voided: '1' });
    if (fromDay) query.set('from', fromDay);
    if (toDay) query.set('to', toDay);
    api<{ days: Day[] }>(`/api/reports/days?${query}`).then((body) => { setServer(body.days); setError(''); }).catch(() => setError(tx('reports.028')));
  }, [online, range, kind, pocket, fromDay, toDay, version]);
  const pending = (local ?? []).filter((row) => inRange(row.date, range, fromDay, toDay) && matchesKind(row.txn_type, kind) && (!pocket || row.pocket_id === pocket));
  const seen = new Set(pending.map((row) => row.id));
  const days: Day[] = server.filter((day) => inRange(day.date, range, fromDay, toDay)).map((day) => ({ date: day.date, lines: [...pending.filter((row) => row.date === day.date), ...day.lines.filter((line) => !seen.has(line.id))] }));
  for (const row of pending) {
    if (days.some((day) => day.date === row.date)) continue;
    days.push({ date: row.date, lines: pending.filter((item) => item.date === row.date) });
  }
  days.sort((a, b) => b.date.localeCompare(a.date));
  const lineBits = (line: Line) => [kindLabel[line.txn_type], pocketName[line.pocket_id], line.phone, line.party, wrote(line.actor), line.pending ? tx('reports.024') : '', stamp(line.created_at), taka(line.amount_paisa, settings?.digits)];
  const listed = days.map((day) => matchesQuery(find, [dayTitle(day.date)]) ? day : { ...day, lines: day.lines.filter((line) => matchesQuery(find, [dayTitle(day.date), ...lineBits(line)])) }).filter((day) => !find.trim() || day.lines.length);
  const lines = listed.flatMap((day) => day.lines);
  const digits = settings?.digits;
  const filtersOn = range !== defaultRange || kind !== '' || pocket !== '' || fromDay !== '' || toDay !== '';
  const chosen = days.find((day) => day.date === openDate);
  const statHit = (line: Line, stat: string) => {
    if (!stat) return true;
    if (stat.startsWith('pocket:')) return line.pocket_id === stat.slice(7);
    return line.txn_type === stat;
  };
  const chosenLines = chosen ? chosen.lines.filter((line) => statHit(line, dayStat) && matchesQuery(find, [dayTitle(chosen.date), ...lineBits(line)])) : [];
  const rangeLabel = fromDay || toDay ? `${fromDay || '…'} – ${toDay || '…'}` : (ranges.find((item) => item.id === range)?.label ?? '');
  const kindText = kinds.find((item) => item.id === kind)?.label ?? tx('reports.023');
  const pocketText = pocket ? (pocketName[pocket] ?? tx('home.011')) : tx('reports.022');
  const stats = (all: Line[]) => {
    const items = all.filter(counted);
    const dhar = dharPaisa(items);
    const pocket = (id: string) => items.filter((line) => line.pocket_id === id).reduce((total, line) => total + line.amount_paisa, 0);
    return [
      { key: 'CASH_IN', tone: 'in', label: tx('reports.025'), amount: taka(sum(items, 'CASH_IN'), digits), money: 'money-gave' },
      { key: 'CASH_OUT', tone: 'out', label: tx('reports.026'), amount: taka(sum(items, 'CASH_OUT'), digits), money: 'money-took' },
      { key: 'pocket:CASH', tone: 'cash', label: tx('pocket.CASH'), amount: taka(pocket('CASH'), digits), money: '' },
      { key: 'pocket:BKASH', tone: 'bkash', label: tx('pocket.BKASH'), amount: taka(pocket('BKASH'), digits), money: '' },
      { key: 'pocket:NAGAD', tone: 'nagad', label: tx('pocket.NAGAD'), amount: taka(pocket('NAGAD'), digits), money: '' },
      { key: 'pocket:ROCKET', tone: 'rocket', label: tx('pocket.ROCKET'), amount: taka(pocket('ROCKET'), digits), money: '' },
      { key: 'FLEXI', tone: 'flexi', label: tx('pocket.FLEXI'), amount: taka(sum(items, 'FLEXI'), digits), money: '' },
      { key: 'pocket:PHARMA', tone: 'pharma', label: tx('pocket.PHARMA'), amount: taka(pocket('PHARMA'), digits), money: '' },
      { key: 'LEND', tone: 'lend', label: tx('home.006'), amount: taka(dhar.given, digits), money: 'money-gave' },
      { key: 'BORROW', tone: 'borrow', label: tx('home.007'), amount: taka(dhar.taken, digits), money: 'money-took' },
      { key: 'REPAY_IN', tone: 'repay-in', label: tx('khata.020'), amount: taka(dhar.backIn, digits), money: 'money-gave' },
      { key: 'REPAY_OUT', tone: 'repay-out', label: tx('khata.021'), amount: taka(dhar.backOut, digits), money: 'money-took' },
      { key: 'pocket:MOBILE', tone: 'mobile', label: tx('pocket.MOBILE'), amount: taka(pocket('MOBILE'), digits), money: '' },
    ];
  };
  const loanKeys = ['LEND', 'BORROW', 'REPAY_IN', 'REPAY_OUT'];
  const splitStats = (items: Line[]) => {
    const rows = stats(items);
    const rest = rows.filter((row) => !loanKeys.includes(row.key) && row.key !== 'pocket:MOBILE');
    return { rest, mobile: rows.find((row) => row.key === 'pocket:MOBILE')!, loans: loanKeys.map((key) => rows.find((row) => row.key === key)!) };
  };
  const pairRows = (rows: ReturnType<typeof stats>) => rows.reduce<Array<ReturnType<typeof stats>>>((pairs, row, index, all) => index % 2 ? pairs : [...pairs, all.slice(index, index + 2)], []);
  const openDay = (date: string, stat: string) => { setOpenDate(date); setDayStat(stat); };
  const goHome = useNavigate();
  const opener = role === 'admin' ? setDetail : undefined;
  const lineDetail = detail && <LineDetail line={detail} digits={digits} onChanged={() => setVersion((n) => n + 1)} onClose={() => setDetail(null)} />;
  usePageBack(focused || Boolean(chosen), () => { if (focused) void goHome({ to: '/' }); else openDay('', ''); });
  const focusTitle = pocket ? (pocketName[pocket] ?? tx('home.011')) : (kinds.find((item) => item.id === kind)?.label ?? tx('reports.029'));
  if (focused) return <div className="report-page">
    <section className="settings-group">
      <h2>{focusTitle}</h2>
      <p className="field-hint">{tx('reports.027', { p: lines.filter(counted).length })}</p>
      {lines.length === 0 && <p className="khata-empty">{tx('reports.030')}</p>}
      <HisabCards items={lines} digits={digits} onOpen={opener} />
    </section>
    {lineDetail}
  </div>;
  return <div className="report-page">
    <div className="report-top">
      <div className="report-actions">
        <button type="button" className={`search-open${finding ? ' on' : ''}`} aria-expanded={finding} onClick={() => { setFinding((shown) => !shown); setFind(''); }}><Search />{tx('core.025')}</button>
        <button type="button" className={`filter-open${filtersOn ? ' on' : ''}`} aria-haspopup="dialog" aria-expanded={open} onClick={() => setOpen(true)}><SlidersHorizontal />{tx('core.026')}</button>
      </div>
    </div>
    {finding && <input className="text-input" aria-label={tx('reports.053')} placeholder={tx('reports.032')} value={find} autoFocus onChange={(event) => setFind(event.target.value)} />}
    {open && <div className="modal-shade" onClick={() => setOpen(false)}><section className="wizard" role="dialog" aria-modal="true" aria-label={tx('core.026')} onClick={(event) => event.stopPropagation()}><div className="wizard-header"><h2>{tx('core.026')}</h2><Button variant="ghost" size="touch" aria-label={tx('core.028')} onClick={() => setOpen(false)}><X /></Button></div><div className="wizard-content report-filters"><p className="field-hint">{tx('reports.021')}</p><div><span>{tx('khata.025')}</span><div className="filter-row filter-range">{ranges.map((item) => <button type="button" key={item.id} className={!fromDay && !toDay && range === item.id ? 'on' : ''} aria-pressed={!fromDay && !toDay && range === item.id} onClick={() => { setFromDay(''); setToDay(''); setRange(item.id); }}>{item.label}</button>)}</div><div className="filter-dates"><label>{tx('khata.030')}<input type="date" aria-label={tx('khata.087')} value={fromDay} onChange={(event) => { setFromDay(event.target.value); setRange('custom'); }} /></label><label>{tx('khata.031')}<input type="date" aria-label={tx('khata.088')} value={toDay} onChange={(event) => { setToDay(event.target.value); setRange('custom'); }} /></label></div></div><div><span>{tx('core.031')}</span><div className="filter-row filter-picks">{kinds.map((item) => <button type="button" key={item.id || 'all'} className={kind === item.id ? 'on' : ''} aria-pressed={kind === item.id} onClick={() => setKind(item.id)}>{item.label}</button>)}</div></div><div><span>{tx('home.011')}</span><div className="filter-row filter-picks"><button type="button" className={pocket === '' ? 'on' : ''} aria-pressed={pocket === ''} onClick={() => setPocket('')}>{tx('reports.022')}</button>{seedPockets.map((item) => <button type="button" key={item.id} className={pocket === item.id ? 'on' : ''} aria-pressed={pocket === item.id} onClick={() => setPocket(item.id)}><PocketMark id={item.id} />{pocketLabel(item.id)}</button>)}</div></div><Button variant="ledger" size="touch" onClick={() => setOpen(false)}>{tx('khata.038')}</Button>{filtersOn && <Button variant="outline" size="touch" onClick={() => { setRange(defaultRange); setKind(''); setPocket(''); setFromDay(''); setToDay(''); }}>{tx('core.029')}</Button>}</div></section></div>}
    {error && <p className="form-error">{error}</p>}
    {!online && <p className="field-hint">{tx('reports.033')}</p>}
    {chosen ? <section className="day-card day-detail">
      <header><h2>{dayTitle(chosen.date)}</h2><span>{tx('reports.027', { p: chosenLines.filter(counted).length })}</span></header>
      <p className="field-hint">{rangeLabel} · {dayStat ? (stats([]).find((row) => row.key === dayStat)?.label ?? kindText) : kindText} · {pocketText}</p>
      {!historyOnly && <div className="day-rows">{stats(chosenLines).map((row) => <div key={row.key}><span><i className={`tone ${row.tone}`} />{row.label}</span><b className={row.money}>{row.amount}</b></div>)}</div>}
      <HisabCards items={chosenLines} digits={digits} onOpen={opener} />
    </section> : <>
    {!historyOnly && <section className="settings-group">
      <h2>{tx('reports.034')}</h2>
      <p className="field-hint">{rangeLabel} · {kindText} · {pocketText} · {tx('reports.027', { p: lines.filter(counted).length })}</p>
      <table className="report-table">
        <tbody>
          {(() => { const { rest, loans, mobile } = splitStats(lines); return [...pairRows(rest), [loans[0], loans[1]], [loans[2], loans[3]], [mobile]]; })().map((pair) => <tr key={pair[0].key}>{pair.map((row) => <td key={row.key}><span className="report-cell"><span><i className={`tone ${row.tone}`} />{row.label}</span><b className={row.money}>{row.amount}</b></span></td>)}</tr>)}
        </tbody>
      </table>
    </section>}
    <section className="settings-group">
      <h2>{tx('reports.035')}</h2>
      {days.length === 0 && <p className="khata-empty">{tx('reports.030')}</p>}
      {days.length > 0 && listed.length === 0 && <p className="khata-empty">{tx('khata.042')}</p>}
      <div className="day-list">{listed.map((day) => <article className="day-card day-summary" key={day.date}>
        <button type="button" className="day-open" onClick={() => openDay(day.date, '')}><span>{dayTitle(day.date)}</span><b>{tx('reports.027', { p: day.lines.filter(counted).length })}<ChevronRight /></b></button>
        {!historyOnly && <div className="stat-grid">{(() => { const { rest, loans, mobile } = splitStats(day.lines); const button = (row: ReturnType<typeof stats>[number]) => <button type="button" key={row.key} onClick={() => openDay(day.date, row.key)}><span><i className={`tone ${row.tone}`} />{row.label}</span><b className={row.money}>{row.amount}<ChevronRight /></b></button>; return <>{rest.map(button)}<div className="stat-pair">{loans.slice(0, 2).map(button)}</div><div className="stat-pair">{loans.slice(2).map(button)}</div>{button(mobile)}</>; })()}</div>}
      </article>)}</div>
    </section></>}
    {lineDetail}
  </div>;
}
