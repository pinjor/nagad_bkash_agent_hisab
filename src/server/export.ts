// The owner's backup file (ADR-0020, BR-41): every row of the shop, with its state, as Excel.
// Never PINs, PIN hashes or session tokens.
import type { SessionUser } from "./auth";
import { db } from "./db";
import { admin } from "./edits";
import { POCKETS } from "./policy";
import { workbook, type Cell, type Sheet } from "./xlsx";
import { storedText } from "../i18n/formats";
import { text, type MessageKey } from "../i18n/text";

// Dates stay `YYYY-MM-DD HH:MM` (Dhaka) in every language: a backup is data to sort and filter, not prose.
const DHAKA = "YYYY-MM-DD HH24:MI";

const taka = (paisa: unknown) => Number(paisa) / 100;

/** The file's words in the downloader's language (ADR-0026): English for `en`, else today's Bangla. */
function labels(english: boolean) {
  const lang = english ? "en" : "bn";
  const say = (key: string, params?: Record<string, string>) => text(lang, `backup.${key}` as MessageKey, params);
  const known = (prefix: string, value: unknown) => {
    const key = `${prefix}${String(value ?? "")}` as MessageKey;
    const said = text(lang, key);
    return said === key ? String(value ?? "") : said;
  };
  return {
    say,
    stored: (value: unknown) => storedText(lang, String(value ?? "")),
    pocket: (id: unknown) => known("pocket.", id),
    kind: (type: unknown) => known("backup.kind.", type),
    loanState: (status: unknown) => known("backup.loan.", status),
    entity: (name: unknown) => known("backup.entity.", name),
    yes: (value: unknown) => say(value ? "yes" : "no"),
    state: (status: unknown) => say(status === "active" ? "active" : "voided"),
  };
}

/** A period of Dhaka days, both ends included (ADR-0023). */
export type ExportRange = { from: string; to: string };

const DAY = /^\d{4}-\d{2}-\d{2}$/;
const realDay = (value: string) => DAY.test(value) && new Date(`${value}T00:00:00Z`).toISOString().slice(0, 10) === value;

/** `from`/`to` query values: neither means all time; both must be real days, start not after end, else bad_range. */
export function exportRange(from: string | null, to: string | null): ExportRange | undefined {
  if (!from && !to) return undefined;
  if (!from || !to || !realDay(from) || !realDay(to) || from > to) throw new Error("bad_range");
  return { from, to };
}

export async function exportSheets(actor: SessionUser, range?: ExportRange): Promise<Sheet[]> {
  admin(actor);
  const sql = await db();
  const shop = actor.shop_id;
  // A period keeps the rows of its Dhaka days; people and staff are always whole (ADR-0023).
  const onDay = (column: ReturnType<typeof sql>) => (range ? sql`and ${column} between ${range.from} and ${range.to}` : sql``);
  const [meta] = await sql<{ name: string; now: string }[]>`select name, to_char(now() at time zone 'Asia/Dhaka', ${DHAKA}) as now from shops where id = ${shop}`;
  const [me] = await sql<{ lang: string | null }[]>`select lang from users where id = ${actor.id} and shop_id = ${shop}`;
  const { say, stored, pocket, kind, loanState, entity, yes, state } = labels(me?.lang === "en");
  const balances = await sql<{ pocket_id: string; amount: string }[]>`
    select l.pocket_id, sum(l.amount_paisa)::text as amount from txn_legs l join transactions t on t.id = l.txn_id
    where l.shop_id = ${shop} and t.status = 'active' group by l.pocket_id`;
  const legs = await sql<{ id: string; txn_type: string; date: string; time: string; pocket_id: string | null; amount_paisa: string | null; phone: string; party: string; status: string; void_reason: string; edited: boolean; writer: string }[]>`
    select t.id, t.txn_type, t.date::text as date, to_char(t.created_at at time zone 'Asia/Dhaka', 'HH24:MI') as time, l.pocket_id, l.amount_paisa,
      t.phone, t.party, t.status, coalesce(t.void_reason, '') as void_reason, t.edited_at is not null as edited, coalesce(u.name, '') as writer
    from transactions t left join txn_legs l on l.txn_id = t.id and l.shop_id = t.shop_id left join users u on u.id = t.created_by
    where t.shop_id = ${shop} ${onDay(sql`t.date`)} order by t.created_at, t.id, l.id`;
  const people = await sql<{ name: string; phone: string; at: string; writer: string; deleted: boolean }[]>`
    select p.name, p.phone, to_char(p.created_at at time zone 'Asia/Dhaka', ${DHAKA}) as at, coalesce(u.name, '') as writer, p.deleted_at is not null as deleted
    from people p left join users u on u.id = p.created_by where p.shop_id = ${shop} order by p.created_at, p.id`;
  const loans = await sql<{ id: string; person: string; direction: string; principal_paisa: string; pocket_id: string; status: string; voided: boolean; opened: string; due: string | null; writer: string; repaid: string }[]>`
    select l.id, coalesce(p.name, '') as person, l.direction, l.principal_paisa, l.pocket_id, l.status, l.voided_at is not null as voided,
      to_char(l.opened_at at time zone 'Asia/Dhaka', ${DHAKA}) as opened, to_char(l.due_at at time zone 'Asia/Dhaka', ${DHAKA}) as due, coalesce(u.name, '') as writer,
      coalesce((select sum(e.amount_paisa) from loan_events e where e.loan_id = l.id and e.type = 'repayment' and e.voided_at is null), 0) as repaid
    from loans l left join people p on p.id = l.person_id left join users u on u.id = l.created_by where l.shop_id = ${shop} ${onDay(sql`(l.opened_at at time zone 'Asia/Dhaka')::date`)} order by l.opened_at, l.id`;
  const repayments = await sql<{ id: string; loan_id: string; person: string; amount_paisa: string; at: string; writer: string; voided: boolean }[]>`
    select e.id, e.loan_id, coalesce(p.name, '') as person, e.amount_paisa, to_char(e.at at time zone 'Asia/Dhaka', ${DHAKA}) as at, coalesce(u.name, '') as writer, e.voided_at is not null as voided
    from loan_events e join loans l on l.id = e.loan_id left join people p on p.id = l.person_id left join users u on u.id = e.actor_id
    where e.shop_id = ${shop} and e.type = 'repayment' ${onDay(sql`(e.at at time zone 'Asia/Dhaka')::date`)} order by e.at, e.id`;
  const info = await sql<{ date: string; phone: string; name: string; address: string; remarks: string; txn_type: string; amount_paisa: string; status: string; writer: string; photos: number }[]>`
    select t.date::text as date, i.phone, i.name, i.address, i.remarks, t.txn_type, t.amount_paisa, t.status, coalesce(u.name, '') as writer,
      (select count(*)::int from customer_photos c where c.shop_id = i.shop_id and c.phone = i.phone and c.deleted_at is null) as photos
    from txn_info i join transactions t on t.id = i.txn_id and t.shop_id = i.shop_id left join users u on u.id = t.created_by
    where i.shop_id = ${shop} ${onDay(sql`t.date`)} order by t.created_at, i.txn_id`;
  const users = await sql<{ name: string; phone: string; role: string; active: boolean; owner: boolean }[]>`
    select u.name, u.phone, u.role, u.active, coalesce(s.owner_id = u.id, false) as owner from users u join shops s on s.id = u.shop_id
    where u.shop_id = ${shop} order by (s.owner_id = u.id) desc nulls last, u.role, u.created_at, u.id`;
  const changes = await sql<{ at: string; actor: string; entity: string; action: string; before: string; after: string; entity_id: string }[]>`
    select to_char(e.at at time zone 'Asia/Dhaka', ${DHAKA}) as at, coalesce(u.name, '') as actor, e.entity, e.action, e.before::text as before, e.after::text as after, e.entity_id
    from ledger_edits e left join users u on u.id = e.actor_id where e.shop_id = ${shop} ${onDay(sql`(e.at at time zone 'Asia/Dhaka')::date`)} order by e.at, e.id`;

  const sheets: Sheet[] = [
    { name: say("sheet.entries"), rows: [["date", "time", "type", "pocket", "amount", "phone", "details", "status", "voidReason", "edited", "writer", "entryId"].map((k) => say(`col.${k}`)),
      ...legs.map((r): Cell[] => [String(r.date), String(r.time), kind(r.txn_type), r.pocket_id == null ? null : pocket(r.pocket_id), r.amount_paisa == null ? null : taka(r.amount_paisa), String(r.phone), String(r.party), state(r.status), stored(r.void_reason), yes(r.edited), stored(r.writer), String(r.id)])] },
    { name: say("sheet.people"), rows: [["name", "phone", "addedOn", "addedBy", "deleted"].map((k) => say(`col.${k}`)),
      ...people.map((r): Cell[] => [String(r.name), String(r.phone), String(r.at), stored(r.writer), yes(r.deleted)])] },
    { name: say("sheet.loans"), rows: [["person", "type", "total", "repaid", "left", "pocket", "opened", "due", "status", "writer", "loanId"].map((k) => say(`col.${k}`)),
      ...loans.map((r): Cell[] => [String(r.person), say(r.direction === "lend" ? "lent" : "borrowed"), taka(r.principal_paisa), taka(r.repaid), taka(Number(r.principal_paisa) - Number(r.repaid)), pocket(r.pocket_id), String(r.opened), r.due == null ? "" : String(r.due), r.voided ? say("voided") : loanState(r.status), stored(r.writer), String(r.id)])] },
    { name: say("sheet.repayments"), rows: [["person", "loanId", "amount", "when", "who", "status", "repaymentId"].map((k) => say(`col.${k}`)),
      ...repayments.map((r): Cell[] => [String(r.person), String(r.loan_id), taka(r.amount_paisa), String(r.at), stored(r.writer), say(r.voided ? "voided" : "active"), String(r.id)])] },
    { name: say("sheet.info"), rows: [["date", "phone", "name", "address", "remark", "entryType", "amount", "entryStatus", "photos", "writer"].map((k) => say(`col.${k}`)),
      ...info.map((r): Cell[] => [String(r.date), String(r.phone), String(r.name), String(r.address), String(r.remarks), kind(r.txn_type), taka(r.amount_paisa), state(r.status), Number(r.photos), stored(r.writer)])] },
    { name: say("sheet.staff"), rows: [["name", "phone", "role", "status"].map((k) => say(`col.${k}`)),
      ...users.map((r): Cell[] => [stored(r.name), String(r.phone), say(r.owner ? "owner" : r.role === "admin" ? "admin" : "staff"), say(r.active ? "active" : "off")])] },
    { name: say("sheet.changes"), rows: [["when", "who", "what", "action", "before", "after", "id"].map((k) => say(`col.${k}`)),
      ...changes.map((r): Cell[] => [String(r.at), stored(r.actor), entity(r.entity), say(r.action === "void" ? "voided" : "edited"), String(r.before), String(r.after), String(r.entity_id)])] },
  ];

  const byPocket = new Map(balances.map((b) => [b.pocket_id, Number(b.amount)]));
  const total = [...byPocket.values()].reduce((a, b) => a + b, 0);
  const summary: Sheet = { name: say("sheet.summary"), rows: [
    [say("item"), say("value")],
    [say("shop"), stored(meta?.name)],
    [say("madeAt"), meta?.now ?? ""],
    [say("period"), range ? say("range", { from: range.from, to: range.to }) : say("allTime")],
    ...POCKETS.map((id): Cell[] => [pocket(id), taka(byPocket.get(id) ?? 0)]),
    [say("total"), taka(total)],
    ...sheets.map((s): Cell[] => [say("rows", { sheet: s.name }), s.rows.length - 1]),
    [say("note"), say("notePhotos")],
    [say("note"), say("noteSum")],
  ] };
  return [summary, ...sheets];
}

/**
 * GET /api/export: the file, named by today's Dhaka date; marks when the owner last took it.
 * With a period it is named by the period and marks nothing: it isn't a whole backup (ADR-0023).
 */
export async function exportFile(actor: SessionUser, range?: ExportRange) {
  const sheets = await exportSheets(actor, range);
  if (range) return { name: `hisab-backup-${range.from}-to-${range.to}.xlsx`, bytes: workbook(sheets) };
  const sql = await db();
  const [stamp] = await sql<{ day: string }[]>`update shops set last_export_at = now() where id = ${actor.shop_id} returning to_char(now() at time zone 'Asia/Dhaka', 'YYYY-MM-DD') as day`;
  return { name: `hisab-backup-${stamp?.day ?? "file"}.xlsx`, bytes: workbook(sheets) };
}
