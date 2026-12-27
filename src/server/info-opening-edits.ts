// Owner edit of a তথ্য record and of শুরুর হিসাব (ADR-0019). The ADR-0017 rules apply: owner only,
// one database transaction with its ledger_edits row, the shop row locked, the total never pushed below zero.
import type { SessionUser } from "./auth";
import { db, type Sql } from "./db";
import { admin, audit, guardTotal, idOf, lockShop, type Tx } from "./edits";
import { POCKETS } from "./policy";

const MAX_PAISA = 100_000_000_000;

function text(value: unknown, max: number, error: string, required = false) {
  const clean = String(value ?? "").trim();
  if (clean.length > max || (required && !clean)) throw new Error(error);
  return clean;
}

/** POST /api/info/{txn_id}/edit: নাম (1–80), ঠিকানা (≤ 200), মন্তব্য (≤ 300). The phone is fixed: photos belong to it. */
export async function editInfo(actor: SessionUser, rawId: string, input: { name?: unknown; address?: unknown; remarks?: unknown }) {
  admin(actor);
  const txnId = idOf(rawId, "bad_info");
  const name = text(input.name, 80, "bad_name", true);
  const address = text(input.address, 200, "bad_address");
  const remarks = text(input.remarks, 300, "bad_remarks");
  const sql = await db();
  return sql.begin(async (tx) => {
    await lockShop(tx, actor.shop_id);
    const rows = await tx<{ phone: string; name: string; address: string; remarks: string; status: string }[]>`
      select i.phone, i.name, i.address, i.remarks, t.status from txn_info i join transactions t on t.id = i.txn_id and t.shop_id = i.shop_id
      where i.txn_id = ${txnId} and i.shop_id = ${actor.shop_id} for update of i`;
    const row = rows[0];
    if (!row) throw new Error("bad_info");
    if (row.status !== "active") throw new Error("already_void");
    await tx`update txn_info set name = ${name}, address = ${address}, remarks = ${remarks}, edited_at = now(), edited_by = ${actor.id} where txn_id = ${txnId} and shop_id = ${actor.shop_id}`;
    await audit(tx, actor, "txn_info", txnId, "edit", { name: row.name, address: row.address, remarks: row.remarks }, { name, address, remarks });
    return { txn_id: txnId, phone: row.phone, name, address, remarks };
  });
}

type Leg = { id: string; pocket_id: string; amount_paisa: string };

async function activeOpening(tx: Tx | Sql, shopId: string) {
  const rows = await tx<{ id: string }[]>`select id from transactions where shop_id = ${shopId} and txn_type = 'OPENING' and status = 'active' order by created_at desc, id desc limit 1`;
  return rows[0]?.id ?? null;
}

const legMap = (legs: Leg[]) => {
  const out: Record<string, number> = {};
  for (const leg of legs) out[leg.pocket_id] = (out[leg.pocket_id] ?? 0) + Number(leg.amount_paisa);
  return out;
};

/** GET /api/opening: the active শুরুর হিসাব and each pocket's amount, or `{ id: null }`. */
export async function openingOf(actor: SessionUser) {
  admin(actor);
  const sql = await db();
  const id = await activeOpening(sql, actor.shop_id);
  if (!id) return { id: null, pockets: {} };
  const legs = await sql<Leg[]>`select id, pocket_id, amount_paisa::text from txn_legs where txn_id = ${id} and shop_id = ${actor.shop_id} order by id`;
  return { id, pockets: legMap(legs) };
}

/** POST /api/opening/edit `{ pockets: { CASH: paisa, … } }`: sets each named pocket's opening amount (≥ 0); others stay.
 * A pocket already at that amount (0 for one with no leg) is left alone, so a form may send every pocket. */
export async function editOpening(actor: SessionUser, input: { pockets?: unknown }) {
  admin(actor);
  const given = input.pockets;
  if (!given || typeof given !== "object" || Array.isArray(given) || !Object.keys(given).length) throw new Error("bad_amount");
  const next: Record<string, number> = {};
  for (const [pocket, value] of Object.entries(given as Record<string, unknown>)) {
    if (!(POCKETS as readonly string[]).includes(pocket)) throw new Error("bad_pocket");
    if (typeof value !== "number" || !Number.isInteger(value) || value < 0 || value > MAX_PAISA) throw new Error("bad_amount");
    next[pocket] = value;
  }
  const sql = await db();
  return sql.begin(async (tx) => {
    await lockShop(tx, actor.shop_id);
    const id = await activeOpening(tx, actor.shop_id);
    if (!id) throw new Error("bad_opening");
    await tx`select id from transactions where id = ${id} for update`;
    const legs = await tx<Leg[]>`select id, pocket_id, amount_paisa::text from txn_legs where txn_id = ${id} and shop_id = ${actor.shop_id} order by id`;
    const was = legMap(legs);
    const before: Record<string, number> = {};
    const after: Record<string, number> = {};
    let delta = 0;
    for (const [pocket, amount] of Object.entries(next)) {
      const old = was[pocket] ?? 0;
      if (old === amount) continue;
      before[pocket] = old;
      after[pocket] = amount;
      delta += amount - old;
    }
    await guardTotal(tx, actor.shop_id, delta);
    for (const pocket of Object.keys(after)) {
      const own = legs.filter((leg) => leg.pocket_id === pocket);
      const [first, ...rest] = own;
      if (first) {
        await tx`update txn_legs set amount_paisa = ${after[pocket] ?? 0} where id = ${first.id} and shop_id = ${actor.shop_id}`;
        for (const extra of rest) await tx`update txn_legs set amount_paisa = 0 where id = ${extra.id} and shop_id = ${actor.shop_id}`;
      } else {
        await tx`insert into txn_legs (id, shop_id, txn_id, pocket_id, amount_paisa) values (${crypto.randomUUID()}, ${actor.shop_id}, ${id}, ${pocket}, ${after[pocket] ?? 0})`;
      }
    }
    const pockets = { ...was, ...after };
    const amount = Object.values(pockets).reduce((sum, value) => sum + value, 0);
    if (Object.keys(after).length) {
      await tx`update transactions set amount_paisa = ${amount}, edited_at = now(), edited_by = ${actor.id} where id = ${id}`;
      await audit(tx, actor, "opening", id, "edit", { pockets: before }, { pockets: after });
    }
    return { id, pockets, amount_paisa: amount };
  });
}
