// ভাষা per person (ADR-0026): saved on the account, applied on the phone at once, and kept pending while offline.
// The latest choice wins; a refresh never overwrites a choice that is still waiting to be sent.
import { db } from './db';
import { api } from './sync';
import { digitsOf, type Lang } from '@/i18n/text';

export const htmlLang = (lang: Lang) => (lang === 'en' ? 'en' : 'bn');

/** Applies [lang] (words and digits) now and sends it to the account. */
export async function chooseLang(lang: Lang) {
  await db.settings.update('main', { lang, digits: digitsOf(lang), lang_pending: true, updated_at: Date.now() });
  void pushLang();
}

let chain: Promise<void> = Promise.resolve();

/** Sends a pending choice, one send at a time; it stays pending when offline or refused. */
export function pushLang(): Promise<void> {
  chain = chain.then(send, send);
  return chain;
}

async function send() {
  const [settings, session] = await Promise.all([db.settings.get('main'), db.session.get('main')]);
  if (!settings?.lang_pending || !settings.lang || !session?.token || session.pending) return;
  const lang = settings.lang;
  try { await api('/api/me/lang', { method: 'POST', body: JSON.stringify({ lang }) }); } catch { return; }
  await db.transaction('rw', db.settings, async () => {
    if ((await db.settings.get('main'))?.lang === lang) await db.settings.update('main', { lang_pending: false });
  });
}

/** The account's language from login or /api/me. Null (never chosen) falls back to the phone's digits. */
export async function adoptLang(server: Lang | null) {
  await db.transaction('rw', db.settings, async () => {
    const settings = await db.settings.get('main');
    if (!settings || settings.lang_pending) return;
    if (server === null) await db.settings.update('main', (row) => { delete row.lang; });
    else await db.settings.update('main', { lang: server, digits: digitsOf(server) });
  });
}

/** A pending choice belongs to the account that made it: dropped at logout and before a new login. */
export async function dropPendingLang() {
  await db.settings.update('main', { lang_pending: false });
}
