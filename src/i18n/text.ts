// One message list for both clients (ADR-0026). Pure, so the server can use it for the backup file.
import messages from './messages.json';
import { number, type Digits } from '../features/foundations/money';

/** bn: Bangla words and digits · bn-en: Bangla words, English digits · en: English words and digits. */
export type Lang = 'bn' | 'bn-en' | 'en';
export type MessageKey = Exclude<keyof typeof messages, '_about'>;
type Plural = { one: string; other: string };
type Entry = { bn: string; en: string | Plural };

export const LANGS: readonly Lang[] = ['bn', 'bn-en', 'en'];
export const isLang = (value: unknown): value is Lang => typeof value === 'string' && (LANGS as readonly string[]).includes(value);
export const digitsOf = (lang: Lang): Digits => (lang === 'bn' ? 'bn' : 'en');

/** The account's language, or for one that never chose: the phone's digits (bn → bn, en → bn-en). */
export function langOf(settings: { lang?: Lang | null | undefined; digits?: Digits | undefined }): Lang {
  if (isLang(settings.lang)) return settings.lang;
  return settings.digits === 'en' ? 'bn-en' : 'bn';
}

/** The text for [key] in [lang], with `{name}` placeholders filled. Numbers follow the language's digits. */
export function text(lang: Lang, key: MessageKey, params: Record<string, string | number> = {}): string {
  const entry = (messages as unknown as Record<string, Entry | undefined>)[key];
  if (!entry || typeof entry !== 'object') return key;
  const raw = lang === 'en' ? entry.en : entry.bn;
  const chosen = typeof raw === 'string' ? raw : params['count'] === 1 ? raw.one : raw.other;
  return chosen.replace(/\{(\w+)\}/g, (whole, name: string) => {
    const value = params[name];
    if (value === undefined) return whole;
    return typeof value === 'number' ? number(value, digitsOf(lang)) : value;
  });
}
