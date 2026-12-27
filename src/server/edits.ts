// Owner edit and বাতিল (ADR-0017). One owner action = one database transaction with its ledger_edits row (I9).
import type { SessionUser } from "./auth";
import type { TransactionSql } from "postgres";
import { db } from "./db";
import { POCKETS, validPhone } from "./policy";

export type Tx = TransactionSql;

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const ENTRY_TYPES = new Set(["CASH_IN", "CASH_OUT", "FLEXI"]);
const OWN_PHONE = new Set(["PHARMA", "MOBILE"]);

export function admin(actor: SessionUser) {
  if (actor.role !== "admin") throw new Error("forbidden");
}

export function idOf(value: unknown, error: string) {
  const id = String(value ?? "");
  if (!UUID.test(id)) throw new Error(error);
  return id;
}

/** Serialises owner changes and syncs of one shop, so the total checks below are exact. */
export async function lockShop(tx: Tx, shopId: string) {
  await tx`select id from shops where id = ${shopId} for update`;
}

/** The total of all pockets: the legs of active transactions (I1). */
export async function shopTotal(tx: Tx, shopId: string) {
  const rows = await tx<{ amount: string }[]>`select coalesce(sum(l.amount_paisa), 0)::bigint as amount from txn_legs l join transactions t on t.id = l.txn_id where l.shop_id = ${shopId} and t.status = 'active'`;
  return Number(rows[0]?.amount ?? 0);
}

/** I8: an owner change may not take the shop total below zero (raising it is always fine). */
export async function guardTotal(tx: Tx, shopId: string, delta: number) {
  if (delta >= 0) return;
  if ((await shopTotal(tx, shopId)) + delta < 0) throw new Error("over_balance");
}

export async function audit(tx: Tx, actor: SessionUser, entity: string, entityId: string, action: "edit" | "void", before: object, after: object) {
  await tx`insert into ledger_edits (id, shop_id, entity, entity_id, action, before, after, actor_id) values (${crypto.randomUUID()}, ${actor.shop_id}, ${entity}, ${entityId}, ${action}, ${tx.json(before as never)}, ${tx.json(after as never)}, ${actor.id})`;
}

type EntryRow = { id: string; txn_type: string; amount_paisa: string; status: string; phone: string; party: string; pocket_id: string; leg_amount: string; legs: number };

async function lockedEntry(tx: Tx, actor: SessionUser, id: string) {
  const rows = await tx<EntryRow[]>`
    select t.id, t.txn_type, t.amount_paisa::text, t.status, t.phone, t.party,
      coalesce(min(l.pocket_id), '') as pocket_id, coalesce(sum(l.amount_paisa), 0)::text as leg_amount, count(l.id)::int as legs
    from transactions t left join txn_legs l on l.txn_id = t.id
    where t.id = ${id} and t.shop_id = ${actor.shop_id}
    group by t.id`;
  const row = rows[0];
  if (!row) throw new Error("bad_entry");
  await tx`select id from transactions where id = ${id} for update`;
  if (!ENTRY_TYPES.has(row.txn_type) || row.legs !== 1) throw new Error("not_editable");
  if (row.status !== "active") throw new Error("already_void");
  return row;
}

export interface EntryEdit { amount_paisa: number; pocket_id: string; phone?: string; party?: string }

/** Checks an entry edit as BR-13 does; returns the stored values. */
function checkEntry(input: EntryEdit) {
  const amount = Number(input.amount_paisa);
  if (!Number.isInteger(amount) || amount <= 0 || amount > 100_000_000_000) throw new Error("bad_amount");
  const pocket = String(input.pocket_id ?? "");
  if (!(POCKETS as readonly string[]).includes(pocket)) throw new Error("bad_pocket");
  if (OWN_PHONE.has(pocket)) {
    const party = String(input.party ?? "").trim().slice(0, 80);
    if (!party) throw new Error("bad_party");
    return { amount, pocket, phone: "", party };
  }
  const phone = validPhone(input.phone);
  if (!phone) throw new Error("bad_phone");
  return { amount, pocket, phone, party: "" };
}

export async function editEntry(actor: SessionUser, rawId: string, input: EntryEdit) {
  admin(actor);
  const id = idOf(rawId, "bad_entry");
  const next = checkEntry(input);
  const sql = await db();
  return sql.begin(async (tx) => {
    await lockShop(tx, actor.shop_id);
    const row = await lockedEntry(tx, actor, id);
    // Keep the leg's own sign: CASH_OUT is out, CASH_IN in, and an old FLEXI may be either.
    const sign = Number(row.leg_amount) < 0 ? -1 : 1;
    const signed = sign * next.amount;
    await guardTotal(tx, actor.shop_id, signed - Number(row.leg_amount));
    await tx`update transactions set amount_paisa = ${next.amount}, phone = ${next.phone}, party = ${next.party}, edited_at = now(), edited_by = ${actor.id} where id = ${id}`;
    await tx`update txn_legs set pocket_id = ${next.pocket}, amount_paisa = ${signed} where txn_id = ${id}`;
    const before = { amount_paisa: Number(row.amount_paisa), pocket_id: row.pocket_id, phone: row.phone, party: row.party };
    const after = { amount_paisa: next.amount, pocket_id: next.pocket, phone: next.phone, party: next.party };
    await audit(tx, actor, "transaction", id, "edit", before, after);
    return { id, ...after };
  });
}

export const VOID_REASON = "মালিক বাতিল করেছেন";

export async function voidEntry(actor: SessionUser, rawId: string) {
  admin(actor);
  const id = idOf(rawId, "bad_entry");
  const sql = await db();
  return sql.begin(async (tx) => {
    await lockShop(tx, actor.shop_id);
    const row = await lockedEntry(tx, actor, id);
    await guardTotal(tx, actor.shop_id, -Number(row.leg_amount));
    await tx`update transactions set status = 'void', void_reason = ${VOID_REASON}, voided_at = now(), voided_by = ${actor.id} where id = ${id}`;
    await audit(tx, actor, "transaction", id, "void", { status: "active" }, { status: "void" });
    return { id, status: "void" as const };
  });
}

const ENTITIES = new Set(["transaction", "loan", "loan_event", "person", "txn_info", "opening"]);

/** GET /api/edits: what changed on one record, by whom and when. */
export async function entryHistory(actor: SessionUser, entity: string, rawId: string) {
  admin(actor);
  if (!ENTITIES.has(entity)) throw new Error("bad_entity");
  const id = idOf(rawId, "bad_entity");
  const sql = await db();
  const rows = await sql<{ action: string; before: object; after: object; actor: string; at: Date }[]>`
    select e.action, e.before, e.after, coalesce(u.name, '') as actor, e.at
    from ledger_edits e left join users u on u.id = e.actor_id
    where e.shop_id = ${actor.shop_id} and e.entity = ${entity} and e.entity_id = ${id}
    order by e.at, e.id`;
  return rows.map((row) => ({ action: row.action, before: row.before, after: row.after, actor: row.actor, at: new Date(row.at).toISOString() }));
}

/** POST /api/transactions/{id}/void: the opening undo keeps its old behaviour; entries go through voidEntry. */
export async function voidAny(actor: SessionUser, rawId: string) {
  admin(actor);
  const id = idOf(rawId, "bad_entry");
  const sql = await db();
  const rows = await sql<{ txn_type: string }[]>`select txn_type from transactions where id = ${id} and shop_id = ${actor.shop_id}`;
  if (rows[0]?.txn_type !== "OPENING") return voidEntry(actor, id);
  return sql.begin(async (tx) => {
    const done = await tx`update transactions set status = 'void', void_reason = ${"ফিরিয়ে নিন"}, voided_at = now(), voided_by = ${actor.id} where id = ${id} and shop_id = ${actor.shop_id} and status = 'active' returning id`;
    if (done.length) await audit(tx, actor, "opening", id, "void", { status: "active" }, { status: "void" });
    return { id };
  });
}
