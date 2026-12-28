// The testing-only "সব ডাটা মুছুন" (ADR-0024, BR-42). Off unless the server env HISAB_ALLOW_RESET=1; remove before the
// Play Store release. Wipes one shop's ledger data and keeps the shop, its name, pockets, users (with PINs) and sessions.
// Each reset bumps shops.data_epoch so phones holding unsynced rows from before it drop them (sync-protocol §9).
import { checkPin, type SessionUser } from "./auth";
import { db } from "./db";
import { lockShop } from "./edits";

export const RESET_WORD = "রিসেট";

const switchedOn = () => process.env["HISAB_ALLOW_RESET"] === "1";

/** Whether this user may see and use the reset: the switch is on and they are the shop's owner. */
export function resetAllowed(actor: SessionUser) {
  return switchedOn() && Boolean(actor.owner);
}

export async function resetShop(actor: SessionUser, input: { pin?: unknown; confirm?: unknown }) {
  if (!switchedOn()) throw new Error("reset_off");
  if (!actor.owner) throw new Error("forbidden");
  if (String(input.confirm ?? "").trim() !== RESET_WORD) throw new Error("bad_confirm");
  const sql = await db();
  const rows = await sql<{ pin_hash: string; pin_salt: string }[]>`select pin_hash, pin_salt from users where id = ${actor.id} and shop_id = ${actor.shop_id} and active`;
  const me = rows[0];
  if (!me || !checkPin(String(input.pin ?? ""), me.pin_hash, me.pin_salt)) throw new Error("bad_pin");
  const shop = actor.shop_id;
  const epoch = await sql.begin(async (tx) => {
    await lockShop(tx, shop);
    // Children before parents: info and legs point at entries, events at loans, loans at people.
    await tx`delete from customer_photos where shop_id = ${shop}`;
    await tx`delete from txn_info where shop_id = ${shop}`;
    await tx`delete from ledger_edits where shop_id = ${shop}`;
    await tx`delete from txn_legs where shop_id = ${shop}`;
    await tx`delete from transactions where shop_id = ${shop}`;
    await tx`delete from loan_events where shop_id = ${shop}`;
    await tx`delete from loans where shop_id = ${shop}`;
    await tx`delete from people where shop_id = ${shop}`;
    const next = await tx<{ data_epoch: number }[]>`update shops set data_epoch = data_epoch + 1, data_reset_at = now(), last_export_at = null where id = ${shop} returning data_epoch`;
    return Number(next[0]?.data_epoch ?? 0);
  });
  console.log(`reset: shop ${shop} wiped by user ${actor.id}, data_epoch ${epoch}`);
  return { ok: true as const, data_epoch: epoch };
}
