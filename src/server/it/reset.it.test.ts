// @vitest-environment node
// The testing-only reset and the data epoch (ADR-0024, BR-42).
import { afterAll, afterEach, beforeAll, describe, expect, it } from "vitest";
import type { SessionUser } from "../auth";
import { db, type Sql } from "../db";
import type { SyncBody } from "../policy";
import { fund, itDatabase, pockets, seedShop, syncEntry, syncLoan, syncPerson, syncRepay } from "./harness";

const url = await itDatabase("reset");

describe.skipIf(!url)("test reset (ADR-0024)", () => {
  let sql: Sql;
  let reset: typeof import("../reset");
  let ledger: typeof import("../ledger");
  let sync: typeof import("../sync-apply");
  let auth: typeof import("../auth");
  beforeAll(async () => {
    sql = await db();
    reset = await import("../reset");
    ledger = await import("../ledger");
    sync = await import("../sync-apply");
    auth = await import("../auth");
  });
  afterEach(() => { delete process.env["HISAB_ALLOW_RESET"]; });
  afterAll(async () => { await sql?.end({ timeout: 1 }); });

  /** A shop with an owner whose PIN is 1234, some of everything, and a second admin. */
  async function busyShop(tag: string) {
    const seeded = await seedShop(sql, tag);
    const { hash, salt } = auth.hashPin("1234");
    await sql`update users set pin_hash = ${hash}, pin_salt = ${salt} where id = ${seeded.owner.id}`;
    const admin: SessionUser = { ...seeded.owner, id: crypto.randomUUID(), name: `অ্যাডমিন ${tag}`, owner: false };
    await sql`insert into users (id, shop_id, name, role, pin_hash, pin_salt) values (${admin.id}, ${admin.shop_id}, ${admin.name}, 'admin', ${hash}, ${salt})`;
    await fund(seeded.owner, "CASH", 100000);
    await syncEntry(seeded.staff, { type: "CASH_IN", pocket: "BKASH", amount: 5000, info: { name: "রহিম", phone: "01722222222" } });
    const person = await syncPerson(seeded.owner, "করিম");
    const { loan_id } = await syncLoan(seeded.owner, { person_id: person, direction: "lend", amount: 2000, pocket: "CASH" });
    await syncRepay(seeded.owner, { loan_id, direction: "lend", amount: 500, pocket: "CASH" });
    await sql`insert into customer_photos (id, shop_id, phone, kind, content_type, size_bytes, data, created_at) values (${crypto.randomUUID()}, ${seeded.shop_id}, '01722222222', 'nid', 'image/png', 1, ${Buffer.from([1])}, now())`;
    await sql`insert into ledger_edits (id, shop_id, entity, entity_id, action, actor_id) values (${crypto.randomUUID()}, ${seeded.shop_id}, 'person', ${person}, 'edit', ${seeded.owner.id})`;
    await sql`update shops set last_export_at = now() where id = ${seeded.shop_id}`;
    return { ...seeded, admin };
  }
  const count = async (table: string, shop_id: string) => Number((await sql.unsafe(`select count(*)::int as n from ${table} where shop_id = $1`, [shop_id]))[0]?.["n"]);
  const TABLES = ["transactions", "txn_legs", "people", "loans", "loan_events", "txn_info", "customer_photos", "ledger_edits"];
  const ok = { pin: "1234", confirm: "রিসেট" };

  it("is refused while the switch is off, and nothing changes", async () => {
    const { shop_id, owner } = await busyShop("z1");
    await expect(reset.resetShop(owner, ok)).rejects.toThrow("reset_off");
    expect(await count("transactions", shop_id)).toBeGreaterThan(0);
    expect(reset.resetAllowed(owner)).toBe(false);
  });

  it("only the owner, with the word and the right PIN", async () => {
    process.env["HISAB_ALLOW_RESET"] = "1";
    const { shop_id, owner, admin, staff } = await busyShop("z2");
    expect(reset.resetAllowed(owner)).toBe(true);
    expect(reset.resetAllowed(admin)).toBe(false);
    await expect(reset.resetShop(admin, ok)).rejects.toThrow("forbidden");
    await expect(reset.resetShop(staff, ok)).rejects.toThrow("forbidden");
    await expect(reset.resetShop(owner, { ...ok, confirm: "reset" })).rejects.toThrow("bad_confirm");
    await expect(reset.resetShop(owner, { ...ok, pin: "9999" })).rejects.toThrow("bad_pin");
    expect(await count("transactions", shop_id)).toBeGreaterThan(0);
  });

  it("wipes this shop's data only; keeps the shop, its name, pockets, users and sessions", async () => {
    process.env["HISAB_ALLOW_RESET"] = "1";
    const { shop_id, owner, staff } = await busyShop("z3");
    const other = await busyShop("z3b");
    const token = await auth.createSession(staff.id, shop_id);
    expect(await reset.resetShop(owner, ok)).toEqual({ ok: true, data_epoch: 1 });
    for (const table of TABLES) expect(await count(table, other.shop_id), table).toBeGreaterThan(0);
    for (const table of TABLES) expect(await count(table, shop_id), table).toBe(0);
    const [shop] = await sql<{ name: string; last_export_at: Date | null; data_epoch: number; data_reset_at: Date | null }[]>`select name, last_export_at, data_epoch, data_reset_at from shops where id = ${shop_id}`;
    expect(shop).toMatchObject({ name: owner.shop_name, last_export_at: null, data_epoch: 1 });
    expect(shop?.data_reset_at).not.toBeNull();
    expect(await count("users", shop_id)).toBe(3);
    expect(await count("pockets", shop_id)).toBe(7);
    expect((await sql`select 1 from sessions where token = ${token}`).length).toBe(1);
    const balances = await ledger.balances(owner);
    expect(balances).toMatchObject({ configured: false, lend_open: 0, data_epoch: 1 });
    expect(Object.values(await pockets(sql, shop_id)).every((v) => v === 0)).toBe(true);
    expect((await reset.resetShop(owner, ok)).data_epoch).toBe(2);
  });

  const entry = (created_at: number, epoch?: number): SyncBody & { data_epoch?: number } => {
    const id = crypto.randomUUID();
    return {
      device_id: "it",
      transactions: [{ id, txn_type: "CASH_IN", amount_paisa: 100, date: "2026-12-28", status: "active", created_at, phone: "01711111111", party: "" }],
      legs: [{ id: crypto.randomUUID(), txn_id: id, pocket_id: "CASH", amount_paisa: 100 }],
      people: [{ id: crypto.randomUUID(), name: `মানুষ ${id.slice(0, 4)}`, phone: "", created_at }],
      loans: [], loan_events: [], txn_info: [],
      ...(epoch === undefined ? {} : { data_epoch: epoch }),
    };
  };

  it("a sync with an older epoch is refused whole and stores nothing", async () => {
    process.env["HISAB_ALLOW_RESET"] = "1";
    const { shop_id, owner } = await busyShop("z4");
    await reset.resetShop(owner, ok);
    await expect(sync.applySync(owner, entry(Date.now(), 0))).rejects.toThrow("data_reset");
    expect(await count("transactions", shop_id)).toBe(0);
    const fresh = entry(Date.now() - 3_600_000, 1);
    const result = await sync.applySync(owner, fresh);
    expect(result.accepted.transactions).toEqual([fresh.transactions[0]?.id]);
  });

  it("without an epoch, rows older than the reset are refused data_reset and newer ones are kept", async () => {
    process.env["HISAB_ALLOW_RESET"] = "1";
    const { shop_id, owner } = await busyShop("z5");
    await reset.resetShop(owner, ok);
    const old = entry(Date.now() - 3_600_000);
    const result = await sync.applySync(owner, old);
    expect(result.accepted.transactions).toEqual([]);
    expect(result.rejected).toEqual(expect.arrayContaining([
      { id: old.transactions[0]?.id, reason: "data_reset" },
      { id: old.people[0]?.id, reason: "data_reset" },
    ]));
    expect(await count("transactions", shop_id)).toBe(0);
    expect(await count("txn_legs", shop_id)).toBe(0);
    const later = entry(Date.now() + 1000);
    expect((await sync.applySync(owner, later)).accepted.transactions).toEqual([later.transactions[0]?.id]);
  });

  it("a shop never reset keeps old rows from clients without an epoch", async () => {
    const { owner } = await seedShop(sql, "z6");
    const old = entry(Date.now() - 86_400_000 * 30);
    expect((await sync.applySync(owner, old)).accepted.transactions).toEqual([old.transactions[0]?.id]);
  });

  it("/api/me says reset_allowed for the owner only while the switch is on", async () => {
    const { owner, admin } = await busyShop("z7");
    expect((await ledger.ownProfile(owner)).reset_allowed).toBe(false);
    process.env["HISAB_ALLOW_RESET"] = "1";
    expect((await ledger.ownProfile(owner)).reset_allowed).toBe(true);
    expect((await ledger.ownProfile(admin)).reset_allowed).toBe(false);
  });
});
