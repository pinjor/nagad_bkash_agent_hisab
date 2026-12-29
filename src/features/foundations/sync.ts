import { db, type SessionRow } from './db';
import { adoptLang, dropPendingLang, pushLang } from './lang';
import { isLang } from '@/i18n/text';

export class ApiError extends Error {
  status: number;
  token: string;
  constructor(status: number, message: string, token = "") { super(message); this.status = status; this.token = token; }
}

export async function api<T>(path: string, init?: RequestInit): Promise<T> {
  const session = await db.session.get('main');
  const token = session?.token ?? '';
  const headers = new Headers(init?.headers);
  if (init?.body) headers.set('content-type', 'application/json');
  if (token) headers.set('authorization', `Bearer ${token}`);
  const response = await fetch(path, { ...init, headers, credentials: 'include' });
  const body = await response.json().catch(() => ({}));
  if (!response.ok) throw new ApiError(response.status, body.error || 'failed', token);
  return body as T;
}

export interface Accepted { transactions: string[]; legs: string[]; people: string[]; loans: string[]; loan_events: string[]; txn_info?: string[] }
export interface HomeBalances { pockets: Record<string, number>; lend_open: number; borrow_open: number; lend_count: number; borrow_count: number; configured: boolean; data_epoch?: number }
export interface Today { sale_paisa: number; cash_out_paisa: number; lend_paisa: number; borrow_paisa: number; txn_count: number }

export async function purgeAccepted(accepted: Accepted) {
  await db.transaction('rw', [db.transactions, db.txn_legs, db.people, db.loans, db.loan_events, db.txn_info], async () => {
    if (accepted.transactions.length) await db.transactions.bulkDelete(accepted.transactions);
    // A তথ্য row leaves the outbox with its transaction; it is never sent alone (sync-protocol §6).
    if (accepted.transactions.length) await db.txn_info.bulkDelete(accepted.transactions);
    if (accepted.legs.length) await db.txn_legs.bulkDelete(accepted.legs);
    if (accepted.people.length) await db.people.bulkDelete(accepted.people);
    if (accepted.loans.length) await db.loans.bulkDelete(accepted.loans);
    if (accepted.loan_events.length) await db.loan_events.bulkDelete(accepted.loan_events);
  });
}

/** Empties this device after the shop's test reset (ADR-0024): the outbox, queued photos and the cached ledger. The
 * session and the settings row stay, so nobody is logged out; Home asks for শুরুর হিসাব again. */
export async function wipeLocal() {
  await db.transaction('rw', [db.transactions, db.txn_legs, db.people, db.loans, db.loan_events, db.txn_info, db.photos, db.settings], async () => {
    for (const table of [db.transactions, db.txn_legs, db.people, db.loans, db.loan_events, db.txn_info, db.photos]) await table.clear();
    await db.settings.update('main', (row) => { delete row.cache; row.configured = false; row.updated_at = Date.now(); });
  });
}

/** True when the server's reset count is ahead of the one this device cached: the shop was reset (ADR-0024). */
export function epochChanged(cached?: number, server?: number) {
  return typeof cached === 'number' && typeof server === 'number' && server > cached;
}

/** Every row the server refused as data_reset (written before the shop's reset): gone from every outbox table. */
async function dropReset(rejected: { id: string; reason: string }[]) {
  const ids = rejected.filter((row) => row.reason === 'data_reset').map((row) => row.id);
  if (!ids.length) return;
  await db.transaction('rw', [db.transactions, db.txn_legs, db.people, db.loans, db.loan_events, db.txn_info], async () => {
    for (const table of [db.transactions, db.txn_legs, db.people, db.loans, db.loan_events]) await table.bulkDelete(ids);
    await db.txn_info.bulkDelete(ids);
    await db.txn_legs.where('txn_id').anyOf(ids).delete();
  });
}

export async function countPending() {
  const [txns, people, loans, events] = await Promise.all([db.transactions.count(), db.people.count(), db.loans.count(), db.loan_events.count()]);
  return txns + people + loans + events;
}

export async function buildOutbox() {
  const session = await db.session.get('main');
  const epoch = (await db.settings.get('main'))?.cache?.data_epoch;
  const [transactions, legs, people, loans, loan_events, txn_info] = await Promise.all([
    db.transactions.toArray(), db.txn_legs.toArray(), db.people.toArray(), db.loans.toArray(), db.loan_events.toArray(), db.txn_info.toArray(),
  ]);
  return {
    device_id: session?.device_id ?? 'local',
    ...(typeof epoch === 'number' ? { data_epoch: epoch } : {}),
    transactions: transactions.map((txn) => ({ id: txn.id, txn_type: txn.txn_type, amount_paisa: txn.amount_paisa, date: txn.date, status: txn.status, created_at: txn.created_at, void_reason: txn.void_reason, phone: txn.phone ?? '', party: txn.party ?? '', ...(txn.loan_id ? { loan_id: txn.loan_id } : {}), ...(txn.loan_event_id ? { loan_event_id: txn.loan_event_id } : {}) })),
    legs: legs.map((leg) => ({ id: leg.id, txn_id: leg.txn_id, pocket_id: leg.pocket_id, amount_paisa: leg.amount_paisa })),
    people: people.map((person) => ({ id: person.id, name: String(person.name ?? ''), phone: String(person.phone ?? ''), created_at: Number(person.created_at ?? Date.now()) })),
    loans: loans.map((loan) => ({ id: loan.id, person_id: loan.person_id, direction: loan.direction, principal_paisa: loan.principal_paisa, pocket_id: loan.pocket_id, opened_at: loan.opened_at, due_at: loan.due_at ?? null })),
    loan_events: loan_events.map((event) => ({ id: event.id, loan_id: event.loan_id, type: event.type, amount_paisa: event.amount_paisa, at: event.at, note: event.note })),
    txn_info: txn_info.map((info) => ({ txn_id: info.txn_id, phone: info.phone, name: info.name, address: info.address, remarks: info.remarks, created_at: info.created_at })),
  };
}

export async function countPendingPhotos() {
  return db.photos.count();
}

/** How long a photo the server refused (not 400) waits before its next try: 1, 2, 4 … min, at most 60 (sync-protocol §6a). */
export function photoRetryDelay(fails: number) {
  return Math.min(60_000 * 2 ** Math.max(0, fails - 1), 3_600_000);
}

// Refused photos and when each may be tried again; kept for this tab only.
const photoWait = new Map<string, { fails: number; next: number }>();

/** Sends queued তথ্য photos one at a time: 200 deletes, 400 drops, anything else keeps (sync-protocol §6a). */
export async function uploadPhotos() {
  const result = { sent: 0, dropped: 0, kept: 0 };
  const rows = await db.photos.orderBy('id').toArray();
  rows.sort((a, b) => a.created_at - b.created_at);
  const token = (await db.session.get('main'))?.token ?? '';
  let offline = false;
  for (const row of rows) {
    const wait = photoWait.get(row.id);
    if (offline || (wait && Date.now() < wait.next)) { result.kept += 1; continue; }
    const headers = new Headers({ 'content-type': row.content_type });
    if (token) headers.set('authorization', `Bearer ${token}`);
    try {
      const response = await fetch(`/api/photos/${row.id}?phone=${encodeURIComponent(row.phone)}&kind=${row.kind}`, { method: 'PUT', headers, body: new Blob([row.bytes], { type: row.content_type }), credentials: 'include' });
      if (response.ok) { await db.photos.delete(row.id); photoWait.delete(row.id); result.sent += 1; }
      else if (response.status === 400) { await db.photos.delete(row.id); photoWait.delete(row.id); result.dropped += 1; console.warn('photo dropped', row.id); }
      else {
        const fails = (wait?.fails ?? 0) + 1;
        photoWait.set(row.id, { fails, next: Date.now() + photoRetryDelay(fails) });
        result.kept += 1;
      }
    } catch {
      offline = true;
      result.kept += 1;
    }
  }
  return result;
}

export async function syncPending() {
  const session = await db.session.get('main');
  if (!session) return { pending: await countPending(), rejected: [] as { id: string; reason: string }[] };
  if (session.pending) {
    if (!session.pin) throw new ApiError(400, 'bad_pin');
    const result = await api<SessionRow & { token: string }>('/api/register', { method: 'POST', body: JSON.stringify({ shop_id: session.shop_id, shop_name: session.shop_name, user_id: session.user_id, name: session.name, phone: session.phone ?? '', pin: session.pin }) });
    await db.session.put({ ...session, token: result.token, role: 'admin', pending: false, pin: undefined });
  }
  await pushLang();
  const payload = await buildOutbox();
  const empty = !payload.transactions.length && !payload.people.length && !payload.loans.length && !payload.loan_events.length;
  // With only photos waiting, an empty sync still runs when the epoch is known, so photos from before a reset never upload.
  if (empty && (payload.data_epoch === undefined || !(await countPendingPhotos()))) {
    await uploadPhotos();
    return { pending: 0, rejected: [] as { id: string; reason: string }[] };
  }
  let result: { accepted: Accepted; rejected: { id: string; reason: string }[] };
  try {
    result = await api('/api/sync', { method: 'POST', body: JSON.stringify(payload) });
  } catch (cause) {
    if (!(cause instanceof ApiError && cause.status === 409 && cause.message === 'data_reset')) throw cause;
    await wipeLocal();
    return { pending: 0, rejected: [] as { id: string; reason: string }[] };
  }
  const blocked = result.rejected.filter((row) => row.reason === "admin_only").map((row) => row.id);
  const blockedLegs = (await db.txn_legs.toArray()).filter((leg) => blocked.includes(leg.txn_id)).map((leg) => leg.id);
  await purgeAccepted({
    transactions: [...result.accepted.transactions, ...blocked],
    legs: [...result.accepted.legs, ...blockedLegs],
    people: result.accepted.people,
    loans: result.accepted.loans,
    loan_events: [...result.accepted.loan_events, ...blocked],
  });
  await dropReset(result.rejected);
  await uploadPhotos();
  return { pending: await countPending(), rejected: result.rejected };
}

/** Saves the role `/api/me` returns when it changed (ADR-0022), so menus follow a new role without logging out. Errors change nothing. */
/** লগ আউট: sends a waiting ভাষা first (it belongs to this account), then ends the session, online or not. */
export async function signOut() {
  await pushLang();
  try { await api('/api/logout', { method: 'POST' }); } catch { /* অফলাইনেও বের হবে */ }
  await dropPendingLang();
  await db.session.delete('main');
}

export async function refreshRole() {
  try {
    const me = await api<{ role?: 'admin' | 'employee'; lang?: unknown }>('/api/me');
    if ('lang' in me) await adoptLang(isLang(me.lang) ? me.lang : null);
    const session = await db.session.get('main');
    if (session && (me.role === 'admin' || me.role === 'employee') && me.role !== session.role) await db.session.update('main', { role: me.role });
  } catch { /* keep the saved role */ }
}

export async function undoOpening(id: string) {
  const row = await db.transactions.get(id);
  if (row) {
    await db.transaction('rw', [db.transactions, db.txn_legs, db.settings, db.audit_log], async () => {
      await db.txn_legs.where('txn_id').equals(id).delete();
      await db.transactions.delete(id);
      await db.settings.update('main', { configured: false });
    });
    return;
  }
  await api(`/api/transactions/${id}/void`, { method: 'POST', body: '{}' });
}
