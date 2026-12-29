// Dates, pocket names and stored system text in the reader's language (ADR-0026). Bangla (bn and bn-en) is exactly
// what the screens showed before: toLocale*('bn-BD'), Bangla digits whatever the digits setting. English is built
// by hand so the web and HISAB360 agree to the character. All times are Asia/Dhaka (UTC+6, no daylight saving).
import { STORED } from './stored';
import { text, type Lang, type MessageKey } from './text';

export type DateStyle = 'stamp' | 'longStamp' | 'time' | 'longDate';

const BN: Record<DateStyle, Intl.DateTimeFormatOptions> = {
  stamp: { timeZone: 'Asia/Dhaka', day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' },
  longStamp: { timeZone: 'Asia/Dhaka', day: 'numeric', month: 'long', hour: 'numeric', minute: '2-digit' },
  time: { timeZone: 'Asia/Dhaka', hour: 'numeric', minute: '2-digit' },
  longDate: { timeZone: 'Asia/Dhaka', day: 'numeric', month: 'long', year: 'numeric' },
};
const SHORT = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const LONG = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const DAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const DHAKA = 6 * 60 * 60 * 1000;

const isDay = (value: string | number) => typeof value === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(value);
function instant(value: string | number) {
  const at = new Date(isDay(value) ? `${value}T12:00:00+06:00` : value);
  return Number.isNaN(at.getTime()) ? null : at;
}
function clock(d: Date) {
  const hour = d.getUTCHours() % 12 || 12;
  return `${hour}:${String(d.getUTCMinutes()).padStart(2, '0')} ${d.getUTCHours() < 12 ? 'AM' : 'PM'}`;
}

/** A time or day as the screens show it; '' for a missing or bad value, so one bad row can't break a screen. */
export function formatDate(lang: Lang, value: string | number, style: DateStyle): string {
  if (value === '') return '';
  const at = instant(value);
  if (!at) return '';
  if (lang !== 'en') return style === 'time' ? at.toLocaleTimeString('bn-BD', BN.time) : style === 'longDate' ? at.toLocaleDateString('bn-BD', BN.longDate) : at.toLocaleString('bn-BD', BN[style]);
  const d = new Date(at.getTime() + DHAKA);
  const day = d.getUTCDate(), month = d.getUTCMonth();
  if (style === 'time') return clock(d);
  if (style === 'longDate') return `${day} ${SHORT[month]} ${d.getUTCFullYear()}`;
  return `${day} ${(style === 'stamp' ? SHORT : LONG)[month]}, ${clock(d)}`;
}

/** A রিপোর্ট day heading. Bangla: the date (as before). English: Today, Yesterday, else `Thu, 24 Dec` (+ year if not this year). */
export function dayTitle(lang: Lang, ymd: string, today: string): string {
  if (lang !== 'en') return formatDate(lang, ymd, 'longDate');
  if (ymd === today) return 'Today';
  const [y, m, d] = today.split('-').map(Number);
  const yesterday = new Date(Date.UTC(y!, m! - 1, d! - 1)).toISOString().slice(0, 10);
  if (ymd === yesterday) return 'Yesterday';
  const day = new Date(`${ymd}T00:00:00Z`);
  const year = ymd.slice(0, 4) === today.slice(0, 4) ? '' : ` ${ymd.slice(0, 4)}`;
  return `${DAYS[day.getUTCDay()]}, ${day.getUTCDate()} ${SHORT[day.getUTCMonth()]}${year}`;
}

/** A pocket's name: the list's English for a known id, otherwise the stored (Bangla) name. */
export function pocketName(lang: Lang, id: string, stored: string): string {
  const key = `pocket.${id}` as MessageKey;
  return lang === 'en' && text('en', key) !== key ? text('en', key) : stored;
}

const STORED_KEYS = Object.fromEntries(Object.entries(STORED).map(([name, value]) => [value, `stored.${name}` as MessageKey]));

/** System text read from the database, in the reader's language when it is one the system writes; else as typed. */
export function storedText(lang: Lang, value: string): string {
  const key = STORED_KEYS[value];
  return key && lang === 'en' ? text('en', key) : value;
}
