import { useEffect, useState } from 'react';
import { ArrowRight, ChevronRight, Search, SlidersHorizontal, X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { db, queueLoan, queuePerson, queueRepayment, seedPockets, type CachedPerson } from '../foundations/db';
import { PocketMark } from '../foundations/PocketMark';
import { loansWithPending } from '../foundations/ledger-view';
import { inDateSpan, inDhakaWindow, matchesQuery, number, phoneDigits, phoneOk, taka, toPaisa } from '../foundations/money';
import { useHisab } from '../foundations/Provider';
import { usePageBack, usePageTitle } from '../foundations/Shell';
import { api } from '../foundations/sync';
import { SavedPopup } from '../foundations/SavedPopup';
import { stamp, statusText, wrote, type Loan, type Person } from './khata-shared';
import { PersonDetail } from './PersonDetail';

import { currentLang, tx } from '@/i18n/current';
import { pocketName } from '@/i18n/formats';
import { pocketLabel } from '../foundations/pocket-label';
function nextDhakaDay() {
  const today = new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Dhaka' });
  const [year, month, day] = today.split('-').map(Number);
  return new Date(Date.UTC(year, month - 1, day + 1)).toISOString().slice(0, 10);
}

export function People() {
  const { role, settings, online, syncNow, totals, hidden } = useHisab();
  const [people, setPeople] = useState<Person[]>([]);
  const [loans, setLoans] = useState<Loan[]>([]);
  const [name, setName] = useState(''); const [phone, setPhone] = useState(''); const [adding, setAdding] = useState(false);
  const [personId, setPersonId] = useState(''); const [direction, setDirection] = useState<'lend' | 'borrow'>('lend');
  const [amount, setAmount] = useState(''); const [pocket, setPocket] = useState('CASH');
  const [dueDate, setDueDate] = useState(nextDhakaDay);
  const [repay, setRepay] = useState<Record<string, string>>({});
  const [error, setError] = useState('');
  const [saved, setSaved] = useState<{ title: string; detail: string } | null>(null);
  const [pane, setPane] = useState<'list' | 'write'>('write');
  const [finding, setFinding] = useState(false);
  const [find, setFind] = useState('');
  const [filtering, setFiltering] = useState(false);
  const [loanWay, setLoanWay] = useState('');
  const [loanState, setLoanState] = useState('');
  const [loanWhen, setLoanWhen] = useState('all');
  const [loanFrom, setLoanFrom] = useState('');
  const [loanTo, setLoanTo] = useState('');
  const [openId, setOpenId] = useState('');
  const [step, setStep] = useState<'write' | 'summary'>('write');
  const balance = Object.values(totals).reduce((sum, amount) => sum + amount, 0);
  const money = (value: number) => (hidden ? '৳ ••••' : taka(value, settings?.digits));
  async function load() {
    const localPeople = (await db.people.toArray()).map((row) => ({ id: row.id, name: String(row.name ?? ''), phone: String(row.phone ?? ''), writer: String(row.writer ?? ''), pending: true }));
    const localLoans = await db.loans.toArray();
    const events = await db.loan_events.toArray();
    const names = new Map<string, string>();
    const cache = (await db.settings.get('main'))?.cache;
    const showCached = (peopleRows: CachedPerson[], loanRows: Loan[]) => {
      for (const person of [...peopleRows, ...localPeople]) names.set(person.id, person.name);
      const ids = new Set(peopleRows.map((item) => item.id));
      setPeople([...peopleRows, ...localPeople.filter((item) => !ids.has(item.id))]);
      setLoans(loansWithPending(loanRows, localLoans, events, names) as Loan[]);
    };
    if (!online) { showCached(cache?.people ?? [], (cache?.loans ?? []) as Loan[]); return; }
    try {
      const [remotePeople, remoteLoans] = await Promise.all([api<Person[]>('/api/people'), api<Loan[]>('/api/loans')]);
      showCached(remotePeople, remoteLoans);
    } catch { showCached(cache?.people ?? [], (cache?.loans ?? []) as Loan[]); }
  }
  useEffect(() => { void load(); }, [online]);
  function dueStamp() {
    return dueDate ? Date.parse(`${dueDate}T18:00:00+06:00`) : undefined;
  }
  async function addPerson() {
    const who = name.trim();
    if (!who) return;
    if (phone.trim() && !phoneOk(phone)) { setError(tx('core.015')); return; }
    try {
      const id = await queuePerson(who, phoneDigits(phone)); setPersonId(id); setName(''); setPhone(''); setAdding(false);
      setSaved({ title: tx('khata.069'), detail: who });
      await syncNow(); await load();
    } catch { setError(tx('khata.005')); }
  }
  function loanAmount() {
    try { return toPaisa(amount || '0'); } catch { return null; }
  }
  function reviewLoan() {
    setError('');
    const principal = loanAmount();
    if (principal == null) { setError(tx('core.008')); return; }
    if (!personId) { setError(tx('khata.049')); return; }
    if (!principal) { setError(tx('entry.003')); return; }
    if (direction === 'lend' && principal > balance) { setError(tx('entry.004')); return; }
    setStep('summary');
  }
  async function addLoan() {
    setError('');
    try {
      const principal = loanAmount();
      if (principal == null) { setError(tx('core.008')); return; }
      if (!personId || !principal) { setError(tx('khata.050')); return; }
      if (direction === 'lend' && principal > balance) { setError(tx('entry.004')); return; }
      if (pocket === 'PHARMA' || pocket === 'MOBILE' || (direction === 'borrow' && pocket === 'FLEXI')) { setError(tx('khata.051')); return; }
      await queueLoan({ person_id: personId, direction, principal_paisa: principal, pocket_id: pocket, due_at: dueStamp() });
      setAmount(''); setDueDate(nextDhakaDay()); setStep('write'); setPane('list');
      setSaved({ title: tx('khata.070'), detail: tx('khata.080', { p: direction === 'lend' ? tx('khata.032') : tx('khata.033'), p2: taka(principal, settings?.digits) }) });
      await syncNow(); await load();
    } catch { setError(tx('khata.005')); }
  }
  async function pay(loan: Loan) {
    if (role !== 'admin') return;
    try {
      const paisa = toPaisa(repay[loan.id] || '0');
      if (!paisa) return;
      await queueRepayment({ loan_id: loan.id, amount_paisa: paisa, pocket_id: loan.pocket_id, direction: loan.direction });
      setRepay({ ...repay, [loan.id]: '' });
      setSaved({ title: tx('khata.071'), detail: tx('khata.080', { p: loan.direction === 'lend' ? tx('khata.020') : tx('khata.021'), p2: taka(paisa, settings?.digits) }) });
      await syncNow(); await load();
    } catch { setError(tx('khata.006')); }
  }
  const groups = new Map<string, { id: string; name: string; phone: string; writer: string; loans: Loan[] }>();
  for (const person of people) groups.set(person.id, { id: person.id, name: person.name, phone: person.phone, writer: person.writer ?? '', loans: [] });
  for (const loan of loans) {
    const bucket = groups.get(loan.person_id) ?? { id: loan.person_id, name: loan.person_name, phone: '', writer: '', loans: [] };
    bucket.loans.push(loan);
    groups.set(loan.person_id, bucket);
  }
  const loanOn = loanWay !== '' || loanState !== '' || loanWhen !== 'all' || loanFrom !== '' || loanTo !== '';
  const listed = [...groups.values()].map((group) => {
    const personHit = matchesQuery(find, [group.name, group.phone]);
    const loans = group.loans.filter((loan) => {
      if (loanWay && loan.direction !== loanWay) return false;
      if (loanState === 'open' && loan.status !== 'open') return false;
      if (loanState === 'partial' && loan.status !== 'partial') return false;
      if (loanState === 'closed' && loan.status !== 'closed') return false;
      if (loanFrom || loanTo) { if (!inDateSpan(loan.opened_at, loanFrom, loanTo)) return false; }
      else if (!inDhakaWindow(loan.opened_at, loanWhen)) return false;
      return personHit || matchesQuery(find, [group.name, group.phone, wrote(group.writer), wrote(loan.writer), loan.direction === 'lend' ? tx('khata.032') : tx('khata.033'), statusText(loan), taka(loan.remaining_paisa, settings?.digits), taka(loan.principal_paisa, settings?.digits), stamp(loan.opened_at), loan.due_at ? stamp(loan.due_at) : tx('khata.048'), ...loan.events.map((event) => `${taka(event.amount_paisa, settings?.digits)} ${stamp(event.at)} ${wrote(event.writer)}`)]);
    });
    return { ...group, loans };
  }).filter((group) => (loanOn ? group.loans.length > 0 : matchesQuery(find, [group.name, group.phone]) || group.loans.length > 0));
  const open = [...groups.values()].find((group) => group.id === openId);
  usePageTitle(open?.name ?? '');
  usePageBack(Boolean(open) || step === 'summary', () => { if (open) setOpenId(''); else { setError(''); setStep('write'); } });
  const brief = (group: { loans: Loan[] }) => {
    const lend = group.loans.filter((loan) => loan.direction === 'lend').reduce((sum, loan) => sum + loan.remaining_paisa, 0);
    const borrow = group.loans.filter((loan) => loan.direction === 'borrow').reduce((sum, loan) => sum + loan.remaining_paisa, 0);
    if (!group.loans.length) return tx('khata.045');
    const bits = [lend ? tx('khata.046', { p: taka(lend, settings?.digits) }) : '', borrow ? tx('khata.047', { p: taka(borrow, settings?.digits) }) : ''].filter(Boolean);
    return bits.join(' · ') || tx('khata.037');
  };
  return <div className={`khata-screen ${pane}${open ? ' person' : ''}`}>
    <div className="khata-tabs" role="group" aria-label={tx('khata.081')}>
      <Button variant={pane === 'write' ? 'ledger' : 'outline'} size="touch" aria-pressed={pane === 'write'} onClick={() => setPane('write')}>{tx('khata.041')}</Button>
      <Button variant={pane === 'list' ? 'ledger' : 'outline'} size="touch" aria-pressed={pane === 'list'} onClick={() => setPane('list')}>{tx('khata.072')}</Button>
    </div>
    <div className="khata-compose">
      <section className="khata-loan">
        {step === 'write' ? <>
          <div className="send-kinds" role="group" aria-label={tx('khata.082')}>
            <button type="button" className={`kind-out${direction === 'lend' ? ' on' : ''}`} aria-pressed={direction === 'lend'} onClick={() => setDirection('lend')}>{tx('home.006')}</button>
            <button type="button" className={`kind-in${direction === 'borrow' ? ' on' : ''}`} aria-pressed={direction === 'borrow'} onClick={() => { setDirection('borrow'); if (pocket === 'FLEXI') setPocket('CASH'); }}>{tx('home.007')}</button>
          </div>
          <section className="send-card">
          <div className="pocket-circles entry-pockets" role="group" aria-label={tx('khata.078')}>{seedPockets.filter((item) => item.id !== 'PHARMA' && item.id !== 'MOBILE' && !(direction === 'borrow' && item.id === 'FLEXI')).map((item) => <button type="button" key={item.id} className={`pocket-circle ${item.color}${pocket === item.id ? ' on' : ''}`} aria-pressed={pocket === item.id} onClick={() => setPocket(item.id)}><span className="pocket-bubble"><PocketMark id={item.id} /></span><span className="pocket-name">{pocketName(currentLang(), item.id, item.name_bn)}</span></button>)}</div>
          <section className="send-block">
            <p>{tx('khata.001')}<i className="need" aria-hidden>*</i></p>
            <div className="khata-name-row"><select className="send-phone" aria-label={tx('khata.001')} value={personId} onChange={(event) => setPersonId(event.target.value)}><option value="">{tx('khata.022')}</option>{people.map((person) => <option key={person.id} value={person.id}>{person.name}</option>)}</select><Button className="mini-btn" variant="outline" size="touch" onClick={() => setAdding(true)}>{tx('khata.023')}</Button></div>
          </section>
          </section>
          <section className="send-card">
          <section className="send-amount">
            <p>{tx('core.034')}<i className="need" aria-hidden>*</i></p>
            <label className={`send-figure${amount ? ' has-value' : ''}`}><span aria-hidden>৳</span><input aria-label={tx('core.034')} inputMode="decimal" placeholder="0" value={amount} onChange={(event) => setAmount(event.target.value)} /></label>
          </section>
          <label className="khata-due">{tx('khata.024')}<input aria-label={tx('khata.024')} type="date" value={dueDate} onChange={(event) => setDueDate(event.target.value)} /></label>
          <p className="send-balance">{tx('entry.016', { p: money(balance) })}</p>
          </section>
          {error && <p className="form-error send-error" role="alert">{error}</p>}
          <button type="button" className="send-next" onClick={reviewLoan}>{tx('core.033')}<ArrowRight /></button>
        </> : <section className="send-summary" aria-label={tx('khata.084')}>
          <p className="send-total">{hidden ? '৳ ••••' : `৳${number((loanAmount() ?? 0) / 100, settings?.digits)}`}</p>
          <div className="send-row"><span>{tx('core.031')}</span><b>{direction === 'lend' ? tx('home.006') : tx('home.007')}</b></div>
          <div className="send-row"><span>{tx('home.011')}</span><b><PocketMark id={pocket} />{pocketLabel(pocket)}</b></div>
          <div className="send-row"><span>{tx('khata.001')}</span><b>{people.find((person) => person.id === personId)?.name || tx('khata.002')}</b></div>
          <div className="send-row"><span>{tx('khata.003')}</span><b>{dueDate || tx('khata.004')}</b></div>
          <div className="send-row"><span>{tx('entry.014')}</span><b>{money(balance)}</b></div>
          {error && <p className="form-error send-error" role="alert">{error}</p>}
          <button type="button" className="send-save" onClick={addLoan}>{tx('core.021')}</button>
        </section>}
      </section>
    </div>
    {adding && <div className="modal-shade"><section className="wizard" role="dialog" aria-label={tx('khata.073')}><div className="wizard-header"><h2>{tx('khata.073')}</h2><Button variant="ghost" size="touch" aria-label={tx('core.028')} onClick={() => setAdding(false)}>{tx('khata.085')}</Button></div><div className="wizard-content"><p className="field-hint">{tx('khata.074')}</p><label><span>{tx('shell.078')}<i className="need" aria-hidden>*</i></span><input className="text-input" aria-label={tx('shell.078')} placeholder={tx('khata.075')} value={name} onChange={(event) => setName(event.target.value)} maxLength={60} /></label><label>{tx('khata.076')}<input className="text-input" aria-label={tx('shell.007')} placeholder={tx('shell.008')} inputMode="tel" value={phone} onChange={(event) => setPhone(phoneDigits(event.target.value))} maxLength={11} /></label><Button variant="ledger" size="touch" onClick={addPerson}>{tx('khata.077')}</Button></div></section></div>}
    {pane === 'list' && error && <p className="form-error" role="alert">{error}</p>}
    <div className="finder"><div className="finder-actions"><button type="button" className={`search-open${finding ? ' on' : ''}`} aria-expanded={finding} onClick={() => { setFinding((open) => !open); setFind(''); }}><Search />{tx('core.025')}</button><button type="button" className={`filter-open${loanOn ? ' on' : ''}`} aria-haspopup="dialog" aria-expanded={filtering} onClick={() => setFiltering(true)}><SlidersHorizontal />{tx('core.026')}</button></div>{finding && <input className="text-input" aria-label={tx('khata.086')} placeholder={tx('khata.039')} value={find} autoFocus onChange={(event) => setFind(event.target.value)} />}{filtering && <div className="modal-shade" onClick={() => setFiltering(false)}><section className="wizard" role="dialog" aria-modal="true" aria-label={tx('core.026')} onClick={(event) => event.stopPropagation()}><div className="wizard-header"><h2>{tx('core.026')}</h2><Button variant="ghost" size="touch" aria-label={tx('core.028')} onClick={() => setFiltering(false)}><X /></Button></div><div className="wizard-content report-filters"><div><span>{tx('khata.025')}</span><div className="filter-row">{[['all', tx('khata.026')], ['today', tx('khata.027')], ['7', tx('khata.028')], ['30', tx('khata.029')]].map(([id, label]) => <button type="button" key={id} className={!loanFrom && !loanTo && loanWhen === id ? 'on' : ''} aria-pressed={!loanFrom && !loanTo && loanWhen === id} onClick={() => { setLoanWhen(id); setLoanFrom(''); setLoanTo(''); }}>{label}</button>)}</div><div className="filter-dates"><label>{tx('khata.030')}<input type="date" aria-label={tx('khata.087')} value={loanFrom} onChange={(event) => setLoanFrom(event.target.value)} /></label><label>{tx('khata.031')}<input type="date" aria-label={tx('khata.088')} value={loanTo} onChange={(event) => setLoanTo(event.target.value)} /></label></div></div><div><span>{tx('core.031')}</span><div className="filter-row"><button type="button" className={loanWay === '' ? 'on' : ''} aria-pressed={loanWay === ''} onClick={() => setLoanWay('')}>{tx('khata.026')}</button><button type="button" className={loanWay === 'lend' ? 'on' : ''} aria-pressed={loanWay === 'lend'} onClick={() => setLoanWay('lend')}>{tx('khata.032')}</button><button type="button" className={loanWay === 'borrow' ? 'on' : ''} aria-pressed={loanWay === 'borrow'} onClick={() => setLoanWay('borrow')}>{tx('khata.033')}</button></div></div><div><span>{tx('khata.034')}</span><div className="filter-row"><button type="button" className={loanState === '' ? 'on' : ''} aria-pressed={loanState === ''} onClick={() => setLoanState('')}>{tx('khata.026')}</button><button type="button" className={loanState === 'open' ? 'on' : ''} aria-pressed={loanState === 'open'} onClick={() => setLoanState('open')}>{tx('khata.035')}</button><button type="button" className={loanState === 'partial' ? 'on' : ''} aria-pressed={loanState === 'partial'} onClick={() => setLoanState('partial')}>{tx('khata.036')}</button><button type="button" className={loanState === 'closed' ? 'on' : ''} aria-pressed={loanState === 'closed'} onClick={() => setLoanState('closed')}>{tx('khata.037')}</button></div></div><Button variant="ledger" size="touch" onClick={() => setFiltering(false)}>{tx('khata.038')}</Button>{loanOn && <Button variant="outline" size="touch" onClick={() => { setLoanWay(''); setLoanState(''); setLoanWhen('all'); setLoanFrom(''); setLoanTo(''); }}>{tx('core.029')}</Button>}</div></section></div>}</div>
    {saved && <SavedPopup title={saved.title} detail={saved.detail} onClose={() => setSaved(null)} />}
    {open ? <PersonDetail group={open} pending={Boolean(people.find((person) => person.id === open.id)?.pending)} repay={repay} onRepay={(id, value) => setRepay({ ...repay, [id]: value })} onPay={pay} onChanged={() => void load()} onGone={() => { setSaved({ title: tx('khata.058'), detail: open.name }); setOpenId(''); }} /> : <div className="loan-list">{groups.size === 0 && <p className="khata-empty">{tx('khata.040')}</p>}{groups.size > 0 && listed.length === 0 && <p className="khata-empty">{tx('khata.042')}</p>}{listed.map((group) => <button type="button" className="khata-person-card" key={group.id} onClick={() => { setOpenId(group.id); setPane('list'); }}><span><strong>{group.name}</strong><small>{group.phone || tx('khata.007')} · {brief(group)}</small></span><ChevronRight /></button>)}</div>}
  </div>;
}
