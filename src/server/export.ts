// The owner's backup file (ADR-0020, BR-41): every row of the shop, with its state, as Excel.
// Never PINs, PIN hashes or session tokens.
import type { SessionUser } from "./auth";
import { db } from "./db";
import { admin } from "./edits";
import { POCKETS } from "./policy";
import { workbook, type Cell, type Sheet } from "./xlsx";

const POCKET_NAME: Record<string, string> = { CASH: "হাতে নগদ", BKASH: "বিকাশ", NAGAD: "নগদ", ROCKET: "রকেট", FLEXI: "ফ্লেক্সিলোড", PHARMA: "ফার্মেসি", MOBILE: "মোবাইল" };
const KIND: Record<string, string> = { CASH_IN: "টাকা ঢুকেছে", CASH_OUT: "টাকা বের হয়েছে", FLEXI: "ফ্লেক্সিলোড", LEND: "ধার দিয়েছি", BORROW: "ধার নিয়েছি", REPAY_IN: "ফেরত পেয়েছি", REPAY_OUT: "ফেরত দিয়েছি", OPENING: "শুরুর হিসাব" };
const LOAN_STATE: Record<string, string> = { open: "চালু", partial: "আংশিক", closed: "শোধ" };
const ENTITY: Record<string, string> = { transaction: "হিসাব", loan: "ধার", loan_event: "ফেরত", person: "মানুষ", txn_info: "তথ্য", opening: "শুরুর হিসাব" };
const DHAKA = "YYYY-MM-DD HH24:MI";

const taka = (paisa: unknown) => Number(paisa) / 100;
const pocket = (id: unknown) => POCKET_NAME[String(id ?? "")] ?? String(id ?? "");
const yes = (value: unknown) => (value ? "হ্যাঁ" : "না");
const state = (status: unknown) => (status === "active" ? "চালু" : "বাতিল");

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
    { name: "হিসাব", rows: [["তারিখ", "সময়", "ধরন", "পকেট", "টাকা", "ফোন", "নাম / বিবরণ", "অবস্থা", "বাতিলের কারণ", "এডিট হয়েছে", "কে লিখেছে", "হিসাব আইডি"],
      ...legs.map((r): Cell[] => [String(r.date), String(r.time), KIND[String(r.txn_type)] ?? String(r.txn_type), r.pocket_id == null ? null : pocket(r.pocket_id), r.amount_paisa == null ? null : taka(r.amount_paisa), String(r.phone), String(r.party), state(r.status), String(r.void_reason), yes(r.edited), String(r.writer), String(r.id)])] },
    { name: "মানুষ", rows: [["নাম", "ফোন", "কবে যোগ", "কে যোগ করেছে", "মুছে ফেলা হয়েছে"],
      ...people.map((r): Cell[] => [String(r.name), String(r.phone), String(r.at), String(r.writer), yes(r.deleted)])] },
    { name: "ধার", rows: [["মানুষ", "ধরন", "মোট", "ফেরত হয়েছে", "বাকি", "পকেট", "কবে খোলা", "কবে ফেরত আশা", "অবস্থা", "কে লিখেছে", "ধার আইডি"],
      ...loans.map((r): Cell[] => [String(r.person), r.direction === "lend" ? "দিয়েছি" : "নিয়েছি", taka(r.principal_paisa), taka(r.repaid), taka(Number(r.principal_paisa) - Number(r.repaid)), pocket(r.pocket_id), String(r.opened), r.due == null ? "" : String(r.due), r.voided ? "বাতিল" : LOAN_STATE[String(r.status)] ?? String(r.status), String(r.writer), String(r.id)])] },
    { name: "ফেরত", rows: [["মানুষ", "ধার আইডি", "টাকা", "কখন", "কে", "অবস্থা", "ফেরত আইডি"],
      ...repayments.map((r): Cell[] => [String(r.person), String(r.loan_id), taka(r.amount_paisa), String(r.at), String(r.writer), r.voided ? "বাতিল" : "চালু", String(r.id)])] },
    { name: "তথ্য", rows: [["তারিখ", "ফোন", "নাম", "ঠিকানা", "মন্তব্য", "হিসাবের ধরন", "টাকা", "হিসাবের অবস্থা", "ছবি", "কে লিখেছে"],
      ...info.map((r): Cell[] => [String(r.date), String(r.phone), String(r.name), String(r.address), String(r.remarks), KIND[String(r.txn_type)] ?? String(r.txn_type), taka(r.amount_paisa), state(r.status), Number(r.photos), String(r.writer)])] },
    { name: "কর্মচারী", rows: [["নাম", "ফোন", "ভূমিকা", "অবস্থা"],
      ...users.map((r): Cell[] => [String(r.name), String(r.phone), r.owner ? "মালিক" : r.role === "admin" ? "অ্যাডমিন" : "কর্মচারী", r.active ? "চালু" : "বন্ধ"])] },
    { name: "বদলের ইতিহাস", rows: [["কখন", "কে", "কী", "কাজ", "আগে", "পরে", "আইডি"],
      ...changes.map((r): Cell[] => [String(r.at), String(r.actor), ENTITY[String(r.entity)] ?? String(r.entity), r.action === "void" ? "বাতিল" : "এডিট", String(r.before), String(r.after), String(r.entity_id)])] },
  ];

  const byPocket = new Map(balances.map((b) => [b.pocket_id, Number(b.amount)]));
  const total = [...byPocket.values()].reduce((a, b) => a + b, 0);
  const summary: Sheet = { name: "সারাংশ", rows: [
    ["বিষয়", "মান"],
    ["দোকান", meta?.name ?? ""],
    ["ফাইল তৈরির সময়", meta?.now ?? ""],
    ["সময়কাল", range ? `${range.from} থেকে ${range.to}` : "সব সময়"],
    ...POCKETS.map((id): Cell[] => [POCKET_NAME[id] ?? id, taka(byPocket.get(id) ?? 0)]),
    ["মোট", taka(total)],
    ...sheets.map((s): Cell[] => [`${s.name}: সারি`, s.rows.length - 1]),
    ["নোট", "ছবি এই ফাইলে নেই, সার্ভারের ব্যাকআপে আছে"],
    ["নোট", "হিসাব শিটে একটি পকেটের চালু সারির টাকা যোগ করলে সেই পকেটের ব্যালেন্স হয়"],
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
