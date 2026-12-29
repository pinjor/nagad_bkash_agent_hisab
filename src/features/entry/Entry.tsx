import { useState } from 'react';
import { ArrowRight } from 'lucide-react';
import { seedPockets, queueEntry, queuePhotos } from '../foundations/db';
import { toPaisa, taka, number, phoneDigits, phoneOk } from '../foundations/money';
import { useHisab } from '../foundations/Provider';
import { PocketMark } from '../foundations/PocketMark';
import { SavedPopup } from '../foundations/SavedPopup';
import { usePageBack } from '../foundations/Shell';
import { TothySection } from './TothySection';
import { emptyTothy, kindLabel as photoKind, ownPhone, tothyError, tothyPhone } from './tothy';

import { currentLang, tx } from '@/i18n/current';
import { pocketName } from '@/i18n/formats';
const kinds = [{ id: 'CASH_IN', get label() { return tx('entry.001'); } }, { id: 'CASH_OUT', get label() { return tx('entry.002'); } }] as const;
const kindLabel: Record<'CASH_IN' | 'CASH_OUT', string> = { get CASH_IN() { return tx('entry.001'); }, get CASH_OUT() { return tx('entry.002'); } };
const pocketLabel = (id: string) => { const pocket = seedPockets.find((p) => p.id === id); return pocket ? pocketName(currentLang(), pocket.id, pocket.name_bn) : tx('home.011'); };

export function Entry({ infoOpen = false }: { infoOpen?: boolean }) {
  const { settings, syncNow, totals, hidden, online } = useHisab();
  const [tothy, setTothy] = useState(() => emptyTothy(infoOpen));
  const [step, setStep] = useState<'write' | 'summary'>('write');
  const [kind, setKind] = useState<(typeof kinds)[number]['id']>('CASH_IN');
  const [pocket, setPocket] = useState('CASH');
  const [phone, setPhone] = useState('');
  const [item, setItem] = useState('');
  const [qty, setQty] = useState('');
  const [value, setValue] = useState('');
  const [error, setError] = useState('');
  const [saved, setSaved] = useState<{ title: string; detail: string } | null>(null);
  const digits = settings?.digits;
  const balance = Object.values(totals).reduce((sum, amount) => sum + amount, 0);
  const money = (amount: number) => (hidden ? '৳ ••••' : taka(amount, digits));
  const dial = phoneDigits(phone);
  const skipPhone = pocket === 'PHARMA' || pocket === 'MOBILE';
  const parsed = (() => { try { return toPaisa(value || '0'); } catch { return null; } })();
  const shown = parsed == null ? '' : number(parsed / 100, digits);
  const party = pocket === 'PHARMA' ? `${item.trim()} × ${qty.trim()}` : pocket === 'MOBILE' ? item.trim() : '';
  usePageBack(step === 'summary', () => { setError(''); setStep('write'); });

  function ready() {
    if (parsed == null) return tx('core.008');
    if (!parsed) return tx('entry.003');
    if (kind === 'CASH_OUT' && parsed > balance) return tx('entry.004');
    if (pocket === 'PHARMA' && !item.trim()) return tx('entry.005');
    if (pocket === 'PHARMA' && !qty.trim()) return tx('entry.006');
    if (pocket === 'MOBILE' && !item.trim()) return tx('entry.007');
    if (!skipPhone && !phoneOk(dial)) return tx('core.015');
    return tothyError(tothy, pocket) ?? '';
  }

  function review() {
    const problem = ready();
    setError(problem);
    if (!problem) setStep('summary');
  }

  async function save() {
    setError('');
    try {
      const problem = ready();
      if (problem) { setError(problem); return; }
      const amount = toPaisa(value || '0');
      const infoPhone = tothyPhone(tothy, pocket, dial);
      const info = tothy.open ? { phone: infoPhone, name: tothy.name, address: tothy.address, remarks: tothy.remarks } : undefined;
      await queueEntry(kind, pocket, amount, info ? { phone: skipPhone ? '' : dial, party, info } : { phone: skipPhone ? '' : dial, party });
      if (info && tothy.photos.length) await queuePhotos(infoPhone, tothy.photos.map((p) => ({ kind: p.kind, blob: p.blob })));
      tothy.photos.forEach((p) => URL.revokeObjectURL(p.url));
      setTothy(emptyTothy(infoOpen));
      setValue('');
      setPhone('');
      setItem('');
      setQty('');
      setStep('write');
      setSaved({ title: tx('entry.015'), detail: tx('entry.037', { p: kindLabel[kind], p2: pocketLabel(pocket), p3: taka(amount, digits) }) });
      await syncNow();
    } catch { setError(tx('shell.001')); }
  }

  return <div className="send-sheet">
    {step === 'write' ? <>
      <div className="send-kinds" role="group" aria-label={tx('core.031')}>
        {kinds.map((item) => <button type="button" key={item.id} className={`${item.id === 'CASH_IN' ? 'kind-in' : 'kind-out'}${kind === item.id ? ' on' : ''}`} aria-pressed={kind === item.id} onClick={() => setKind(item.id)}>{item.label}</button>)}
      </div>
      {/* পকেট, then টাকার পরিমাণ, then ফোন (ADR-0016). */}
      <section className="send-card">
      <div className="pocket-circles entry-pockets" role="group" aria-label={tx('home.011')}>
        {seedPockets.map((item) => <button type="button" key={item.id} className={`pocket-circle ${item.color}${pocket === item.id ? ' on' : ''}`} aria-pressed={pocket === item.id} onClick={() => setPocket(item.id)}><span className="pocket-bubble"><PocketMark id={item.id} /></span><span className="pocket-name">{pocketLabel(item.id)}</span></button>)}
      </div>
      </section>
      <section className="send-card">
      <section className="send-amount">
        <p>{tx('core.034')}<i className="need" aria-hidden>*</i></p>
        <label className={`send-figure${value ? ' has-value' : ''}`}>
          <span aria-hidden>৳</span>
          <input aria-label={tx('core.034')} inputMode="decimal" placeholder="0" value={value} onChange={(event) => setValue(event.target.value)} />
        </label>
      </section>
      <p className="send-balance">{tx('entry.016', { p: money(balance) })}</p>
      </section>
      <section className="send-card">
      {!skipPhone && <section className="send-block">
        <p>{tx('shell.007')}<i className="need" aria-hidden>*</i></p>
        <input className="send-phone" aria-label={tx('shell.007')} placeholder={tx('entry.017')} inputMode="tel" maxLength={11} value={phone} onChange={(event) => setPhone(phoneDigits(event.target.value))} />
      </section>}
      {pocket === 'PHARMA' && <section className="send-block">
        <p>{tx('entry.008')}<i className="need" aria-hidden>*</i></p>
        <input className="send-phone" aria-label={tx('entry.008')} placeholder={tx('entry.018')} maxLength={80} value={item} onChange={(event) => setItem(event.target.value)} />
        <p>{tx('entry.009')}<i className="need" aria-hidden>*</i></p>
        <input className="send-phone" aria-label={tx('entry.009')} placeholder={tx('entry.019')} inputMode="numeric" maxLength={8} value={qty} onChange={(event) => setQty(event.target.value)} />
      </section>}
      {pocket === 'MOBILE' && <section className="send-block">
        <p>{tx('entry.010')}<i className="need" aria-hidden>*</i></p>
        <input className="send-phone" aria-label={tx('entry.010')} placeholder={tx('entry.020')} maxLength={80} value={item} onChange={(event) => setItem(event.target.value)} />
      </section>}
      </section>
      <TothySection pocket={pocket} entryPhone={dial} value={tothy} onChange={setTothy} online={online} digits={digits} />
      {error && <p className="form-error send-error" role="alert">{error}</p>}
      <button type="button" className="send-next" onClick={review}>{tx('core.033')}<ArrowRight /></button>
    </> : <section className="send-summary" aria-label={tx('entry.039')}>
      <p className="send-total">{hidden ? '৳ ••••' : `৳${shown}`}</p>
      <div className="send-row"><span>{tx('core.031')}</span><b>{kindLabel[kind]}</b></div>
      <div className="send-row"><span>{tx('home.011')}</span><b><PocketMark id={pocket} />{pocketLabel(pocket)}</b></div>
      {pocket === 'PHARMA' && <div className="send-row"><span>{tx('entry.008')}</span><b>{item.trim()}</b></div>}
      {pocket === 'PHARMA' && <div className="send-row"><span>{tx('entry.009')}</span><b>{qty.trim()}</b></div>}
      {pocket === 'MOBILE' && <div className="send-row"><span>{tx('entry.010')}</span><b>{item.trim()}</b></div>}
      {!skipPhone && <div className="send-row"><span>{tx('shell.007')}</span><b>{dial}</b></div>}
      {tothy.open && ownPhone(pocket) && <div className="send-row"><span>{tx('entry.011')}</span><b>{tothyPhone(tothy, pocket, dial)}</b></div>}
      {tothy.open && <div className="send-row"><span>{tx('shell.078')}</span><b>{tothy.name.trim()}</b></div>}
      {tothy.open && tothy.photos.length > 0 && <div className="send-row"><span>{tx('entry.012')}</span><b>{tx('entry.013', { p: tothy.photos.length, p2: tothy.photos.map((p) => photoKind[p.kind]).join(', ') })}</b></div>}
      <div className="send-row"><span>{tx('entry.014')}</span><b>{money(balance)}</b></div>
      {error && <p className="form-error send-error" role="alert">{error}</p>}
      <button type="button" className="send-save" onClick={save}>{tx('core.021')}</button>
    </section>}
    {saved && <SavedPopup title={saved.title} detail={saved.detail} onClose={() => setSaved(null)} />}
  </div>;
}
