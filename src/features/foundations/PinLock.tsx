import { useEffect, useRef, useState } from 'react';
import { Volume2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Keypad } from './Keypad';
import { db, type Settings } from './db';
import { hashPin, pinFailure } from './security';

import { currentLang, tx } from '@/i18n/current';
import { storedText } from '@/i18n/formats';
function holdForOpen() {
  const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  return new Promise((resolve) => window.setTimeout(resolve, reduce ? 0 : 420));
}

export function PinLock({ settings, onUnlock }: { settings: Settings; onUnlock: () => void }) {
  const [pin, setPin] = useState(''); const [error, setError] = useState(''); const [busy, setBusy] = useState(false); const [opening, setOpening] = useState(false);
  const [blockedUntil, setBlockedUntil] = useState(settings.blocked_until); const [now, setNow] = useState(Date.now());
  const sent = useRef('');
  useEffect(() => { const timer = setInterval(() => setNow(Date.now()), 1000); return () => clearInterval(timer); }, []);
  const blocked = blockedUntil > now;
  async function unlock() {
    if (pin.length !== 4 || busy || blocked) return;
    setBusy(true);
    try {
      const result = await hashPin(pin, settings.pin_salt);
      if (result.hash === settings.pin_hash) {
        await db.settings.update('main', { failed_attempts: 0, blocked_until: 0 });
        setOpening(true);
        await holdForOpen();
        onUnlock();
      }
      else { const current = await db.settings.get('main'); const failure = pinFailure(current?.failed_attempts ?? 0, Date.now()); await db.settings.update('main', failure); setBlockedUntil(failure.blocked_until); setError(tx('shell.056')); setPin(''); }
    } catch { setError(tx('shell.057')); }
    finally { setBusy(false); }
  }
  useEffect(() => {
    if (pin.length < 4) { sent.current = ''; return; }
    if (busy || blocked || opening) return;
    if (sent.current === pin) return;
    sent.current = pin;
    void unlock();
  }, [pin, busy, blocked, opening]);
  const dots = opening ? 'pin-dots opening' : busy ? 'pin-dots checking' : 'pin-dots';
  return <main className={opening ? 'lock-screen opening' : 'lock-screen'}><div className="lock-inner auth-card"><h1>{storedText(currentLang(), settings.shop_name) || tx('shell.005')}</h1><p className="auth-pin-label">{tx('shell.054')}</p><div className={dots} aria-label={tx('shell.010', { p: pin.length })}>{Array.from({ length: 4 }, (_, i) => <span className={i < pin.length ? 'filled' : ''} key={i} />)}</div>
    <div className="form-error" role="status">{blocked ? tx('shell.058', { p: Math.ceil((blockedUntil - now) / 1000) }) : error}</div>
    <Keypad value={pin} onChange={v => { if (!blocked && !opening) setPin(v); }} pin digits={settings.digits} />
    <p className="auth-pin-status" aria-live="polite">{opening || busy ? tx('shell.059') : tx('shell.060')}</p>
    <Button variant="ghost" size="touch" aria-label={tx('shell.061')} onClick={() => { const voice = speechSynthesis.getVoices().find(v => v.lang.startsWith('bn')); if (voice) { const u = new SpeechSynthesisUtterance(tx('shell.062')); u.voice = voice; speechSynthesis.speak(u); } }}><Volume2 />{tx('shell.054')}</Button>
    <p className="lock-note">{tx('shell.063')}</p>
  </div></main>;
}
