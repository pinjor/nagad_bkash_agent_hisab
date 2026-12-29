import { useEffect, useState } from 'react';
import { Link } from '@tanstack/react-router';
import { Store, Eye, EyeOff, Check, Pencil, Phone, Languages, X, UserPlus, LogOut, User, Lock, Wallet, Moon } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { useHisab } from '../foundations/Provider';
import { db } from '../foundations/db';
import { Keypad } from '../foundations/Keypad';
import { hashPin } from '../foundations/security';
import { normalizeDigits, number } from '../foundations/money';
import { ApiError, api, signOut } from '../foundations/sync';
import { OpeningEdit } from './OpeningEdit';
import { BackupRow } from './BackupRow';
import { ResetRow } from './ResetRow';
import { chooseTheme, type ThemeChoice } from '../foundations/theme';
import { chooseLang } from '../foundations/lang';
import { langOf, type Lang } from '@/i18n/text';

import { currentLang, tx } from '@/i18n/current';
import { storedText } from '@/i18n/formats';
// ভাষা (ADR-0026): each choice in its own language, so anyone can find the way back.
const LANGS = (): [Lang, string][] => [['bn', tx('settings.071')], ['bn-en', tx('settings.072')], ['en', 'English']];
const THEMES = (): [ThemeChoice, string][] => [['system', tx('settings.073')], ['light', tx('settings.074')], ['dark', tx('settings.075')]];
export function SettingsPage() {
  const { settings, role, shopName, userName, online, syncNow } = useHisab(); const [opening, setOpening] = useState(false); const [done, setDone] = useState(''); const [lastBackup, setLastBackup] = useState<string | null>(null); const [shop, setShop] = useState(''); const [editing, setEditing] = useState(false); const [error, setError] = useState('');
  const [ownPhone, setOwnPhone] = useState(''); const [ownPin, setOwnPin] = useState(''); const [showPin, setShowPin] = useState(false);
  const [phoneEdit, setPhoneEdit] = useState(false); const [phoneDraft, setPhoneDraft] = useState('');
  const [naming, setNaming] = useState(false); const [nameDraft, setNameDraft] = useState('');
  const [staffCount, setStaffCount] = useState<number | null>(null);
  const [resetAllowed, setResetAllowed] = useState(false);
  useEffect(() => { if (!online) return; api<{ phone?: string; pin?: string; last_export_at?: string | null; owner?: boolean; reset_allowed?: boolean }>('/api/me').then((me) => { setOwnPhone(me.phone ?? ''); setOwnPin(me.pin ?? ''); setLastBackup(me.last_export_at ?? null); setResetAllowed(Boolean(me.owner && me.reset_allowed)); }).catch(() => undefined); }, [online]);
  useEffect(() => { if (!online || role !== 'admin') return; api<unknown[]>('/api/employees').then((rows) => setStaffCount(rows.length)).catch(() => setStaffCount(null)); }, [online, role]);
  const [pinMode, setPinMode] = useState(false); const [pin, setPin] = useState(''); const [oldPin, setOldPin] = useState(''); const [first, setFirst] = useState(''); const [pinStep, setPinStep] = useState(0);
  async function update(fields: Partial<NonNullable<typeof settings>>) { try { await db.settings.update('main', { ...fields, updated_at: Date.now() }); } catch { setError(tx('shell.001')); } }
  function openPin() { setPinMode(true); setPinStep(0); setPin(''); setOldPin(''); setFirst(''); setError(''); }
  async function savePin() {
    if (pin.length !== 4) return;
    if (pinStep === 0) { setOldPin(pin); setPinStep(1); setPin(''); setError(''); return; }
    if (pinStep === 1) { setFirst(pin); setPinStep(2); setPin(''); setError(''); return; }
    if (first !== pin) { setError(tx('settings.013')); setPin(''); return; }
    try {
      await api('/api/pin', { method: 'POST', body: JSON.stringify({ current: oldPin, next: pin }) });
      const result = await hashPin(pin);
      await db.settings.update('main', { pin_hash: result.hash, pin_salt: result.salt, updated_at: Date.now() });
      setOwnPin(pin);
      setPinMode(false); setPin(''); setOldPin(''); setFirst(''); setError('');
    } catch (cause) {
      const wrong = cause instanceof ApiError && cause.message === 'bad_pin';
      setError(wrong ? tx('settings.014') : tx('settings.015'));
      setPinStep(0); setPin(''); setOldPin(''); setFirst('');
    }
  }
  return <><div className="settings-groups">
    <section className="profile-card">
      <div className="profile-head">
        <span className="profile-mark"><User /></span>
        <div className="profile-name">{naming ? <input aria-label={tx('settings.094')} maxLength={60} value={nameDraft} onChange={(event) => setNameDraft(event.target.value)} /> : <h2>{storedText(currentLang(), userName) || tx('khata.002')}</h2>}</div>
        {role === 'admin' && <button type="button" className="profile-edit" aria-label={naming ? tx('settings.025') : tx('settings.026')} onClick={async () => { if (!naming) { setNameDraft(userName); setNaming(true); return; } const next = nameDraft.trim(); if (!next) return; try { const saved = await api<{ name: string }>('/api/me/name', { method: 'POST', body: JSON.stringify({ name: next }) }); await db.session.update('main', { name: saved.name }); await db.settings.update('main', { owner_name: saved.name }); setNaming(false); setError(''); } catch (cause) { setError(cause instanceof ApiError && cause.message === 'name_taken' ? tx('settings.016') : tx('settings.017')); } }}>{naming ? <Check /> : <Pencil />}</button>}
      </div>
      <div className="profile-body">
        <div className="profile-sub phone">
          <div className="profile-lead"><span className="profile-ico"><Phone /></span><span>{tx('shell.007')}</span></div>
          {role === 'admin' && phoneEdit ? <input aria-label={tx('settings.095')} inputMode="tel" maxLength={11} value={phoneDraft} onChange={(event) => setPhoneDraft(normalizeDigits(event.target.value).replace(/\D/g, '').slice(0, 11))} /> : <strong>{ownPhone || tx('khata.007')}</strong>}
          {role === 'admin' && <button type="button" className="sub-edit" aria-label={phoneEdit ? tx('settings.020') : tx('settings.021')} onClick={async () => { if (!phoneEdit) { setPhoneDraft(ownPhone); setPhoneEdit(true); return; } if (!/^01\d{9}$/.test(phoneDraft)) { setError(tx('core.015')); return; } try { const saved = await api<{ phone: string }>('/api/me/phone', { method: 'POST', body: JSON.stringify({ phone: phoneDraft }) }); setOwnPhone(saved.phone); setPhoneEdit(false); setError(''); } catch (cause) { setError(cause instanceof ApiError && cause.message === 'phone_taken' ? tx('settings.018') : tx('settings.019')); } }}>{phoneEdit ? <Check /> : <Pencil />}</button>}
        </div>
        <div className="profile-sub pin">
          <div className="profile-lead"><span className="profile-ico"><Lock /></span><span>{tx('core.032')}</span></div>
          <div className="pin-line"><strong>{showPin ? (ownPin || '••••') : '••••'}</strong><button type="button" className="pin-eye" aria-label={showPin ? tx('settings.022') : tx('settings.023')} onClick={() => setShowPin((open) => !open)}>{showPin ? <EyeOff /> : <Eye />}</button></div>
          <button type="button" className="profile-reset" onClick={openPin}>{tx('settings.024')}</button>
        </div>
      </div>
    </section>
    <div className="settings-side">
    <section className="settings-group"><h2>{tx('settings.086')}</h2><div className="settings-list">
      <article><Store /><div><h3>{tx('settings.087')}</h3>{editing ? <input className="text-input" aria-label={tx('settings.087')} value={shop} maxLength={60} onChange={e => setShop(e.target.value)} /> : <p>{storedText(currentLang(), shopName)}</p>}</div>{role === 'admin' && <Button variant="outline" size="touch" onClick={async () => { if (!editing) { setShop(shopName); setEditing(true); return; } if (!shop.trim()) return; try { await api('/api/shop', { method: 'PATCH', body: JSON.stringify({ name: shop.trim() }) }); await update({ shop_name: shop.trim() }); await db.session.update('main', { shop_name: shop.trim() }); setEditing(false); setError(''); } catch { setError(tx('settings.017')); } }}>{editing ? <Check /> : <Pencil />}</Button>}</article>
      {role === 'admin' && <article><Wallet /><div><h3>{tx('shell.053')}</h3><p>{tx('settings.009')}</p></div><Button variant="outline" size="touch" aria-label={tx('settings.008')} onClick={() => { setDone(''); setOpening(true); }}><Pencil />{tx('khata.052')}</Button></article>}
      {role === 'admin' && <BackupRow last={lastBackup} onSaved={setLastBackup} />}
      <article><Languages /><div><h3>{tx('settings.084')}</h3></div><div className="segmented">{LANGS().map(([value, label]) => { const on = langOf(settings ?? {}) === value; return <Button key={value} variant={on ? 'ledger' : 'ghost'} size="touch" aria-pressed={on} onClick={() => void chooseLang(value)}>{label}</Button>; })}</div></article>
      <article><Moon /><div><h3>{tx('settings.085')}</h3></div><div className="segmented">{THEMES().map(([value, label]) => { const on = (settings?.theme ?? 'light') === value; return <Button key={value} variant={on ? 'ledger' : 'ghost'} size="touch" aria-pressed={on} onClick={() => { chooseTheme(value); void update({ theme: value }); }}>{label}</Button>; })}</div></article>
    </div></section>
    {role === 'admin' && <section className="settings-group"><h2>{tx('shell.027')}</h2><div className="settings-list"><article><UserPlus /><div><h3>{tx('settings.088')}</h3>{staffCount != null && <p>{tx('settings.089', { p: number(staffCount, settings?.digits) })}</p>}</div><Button className="staff-see" variant="outline" size="touch" asChild><Link to="/employees">{tx('khata.038')}</Link></Button></article></div></section>}
    {role === 'admin' && resetAllowed && <ResetRow onBackup={setLastBackup} />}
    <section className="settings-group"><div className="settings-list"><article><LogOut /><div><h3>{tx('shell.079')}</h3></div><Button variant="outline" size="touch" onClick={() => void signOut()}>{tx('shell.079')}</Button></article></div></section>
    </div>
  </div>{error && <p className="form-error" role="alert">{error}</p>}{done && <p className="line-done" role="status">{done}</p>}
  {opening && <OpeningEdit onClose={() => setOpening(false)} onSaved={() => { setOpening(false); setDone(tx('khata.057')); void syncNow(); }} />}
  {pinMode && <div className="modal-shade"><section className="wizard" role="dialog" aria-label={tx('settings.097')}><div className="wizard-header"><h2>{pinStep === 0 ? tx('settings.010') : pinStep === 1 ? tx('settings.011') : tx('settings.012')}</h2><Button variant="ghost" size="touch" aria-label={tx('core.028')} onClick={() => setPinMode(false)}><X /></Button></div><div className="wizard-content"><div className="pin-dots">{Array.from({ length: 4 }, (_, i) => <span key={i} className={i < pin.length ? 'filled' : ''} />)}</div><Keypad value={pin} onChange={setPin} pin digits={settings?.digits} />{error && <p className="form-error">{error}</p>}<Button variant="ledger" size="primary" disabled={pin.length !== 4} onClick={savePin}><Check />{tx('shell.071')}</Button></div></section></div>}
  </>;
}
