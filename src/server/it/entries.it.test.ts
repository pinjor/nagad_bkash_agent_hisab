// @vitest-environment node
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { db, type Sql } from "../db";
import { audits, fund, invariants, itDatabase, pockets, seedShop, syncEntry } from "./harness";

const url = await itDatabase("entries");

describe.skipIf(!url)("entries: owner edit and বাতিল (ADR-0017, sequences 1–6, 23, 24)", () => {
  let sql: Sql;
  let edits: typeof import("../edits");
  let ledger: typeof import("../ledger");
  beforeAll(async () => {
    sql = await db();
    edits = await import("../edits");
    ledger = await import("../ledger");
  });
  afterAll(async () => { await sql?.end({ timeout: 1 }); });

  async function line(actor: Parameters<typeof ledger.dayHistory>[0], id: string, voided = false) {
    const { days } = await ledger.dayHistory(actor, { range: "all", kind: "", pocket: "", voided });
    return days.flatMap((d) => d.lines).find((l) => l.id === id);
  }

  it("1: edit amount and pocket moves the money and marks the line edited", async () => {
    const { shop_id, owner } = await seedShop(sql, "e1");
    const id = await syncEntry(owner, { type: "CASH_IN", pocket: "BKASH", amount: 50000 });
    const before = await ledger.today(owner);
    await edits.editEntry(owner, id, { amount_paisa: 70000, pocket_id: "NAGAD", phone: "01722222222", party: "" });
    const now = await pockets(sql, shop_id);
    expect(now.BKASH).toBe(0);
    expect(now.NAGAD).toBe(70000);
    expect((await ledger.today(owner)).sale_paisa).toBe(before.sale_paisa + 20000);
    const row = await line(owner, id);
    expect(row).toMatchObject({ amount_paisa: 70000, pocket_id: "NAGAD", phone: "01722222222", edited: true, status: "active" });
    const trail = await audits(sql, id);
    expect(trail).toHaveLength(1);
    expect(trail[0]).toMatchObject({ entity: "transaction", action: "edit", actor_id: owner.id, before: { amount_paisa: 50000, pocket_id: "BKASH" }, after: { amount_paisa: 70000, pocket_id: "NAGAD" } });
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("2 and 5: a change that takes the shop total below zero is refused and changes nothing", async () => {
    const { shop_id, owner } = await seedShop(sql, "e2");
    await fund(owner, "CASH", 10000);
    const out = await syncEntry(owner, { type: "CASH_OUT", pocket: "CASH", amount: 8000 });
    await expect(edits.editEntry(owner, out, { amount_paisa: 12000, pocket_id: "CASH", phone: "01711111111", party: "" })).rejects.toThrow("over_balance");
    const income = await syncEntry(owner, { type: "CASH_IN", pocket: "BKASH", amount: 3000 });
    await syncEntry(owner, { type: "CASH_OUT", pocket: "BKASH", amount: 5000 });
    // total is now 10000 - 8000 + 3000 - 5000 = 0; removing the 3000 would make it negative
    await expect(edits.voidEntry(owner, income)).rejects.toThrow("over_balance");
    await expect(edits.editEntry(owner, income, { amount_paisa: 1000, pocket_id: "BKASH", phone: "01711111111", party: "" })).rejects.toThrow("over_balance");
    // raising money is always allowed
    await edits.editEntry(owner, income, { amount_paisa: 4000, pocket_id: "BKASH", phone: "01711111111", party: "" });
    expect(Object.values(await pockets(sql, shop_id)).reduce((a, b) => a + b, 0)).toBe(1000);
    expect(await audits(sql, out)).toHaveLength(0);
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("3 and 4: বাতিল returns the money, hides the line, keeps it with voided=1; twice is already_void", async () => {
    const { shop_id, owner, staff } = await seedShop(sql, "e3");
    await fund(owner, "CASH", 100000);
    const id = await syncEntry(staff, { type: "CASH_OUT", pocket: "NAGAD", amount: 20000, info: { name: "রহিম", phone: "01733333333" } });
    const sale = (await ledger.today(owner)).cash_out_paisa;
    await edits.voidEntry(owner, id);
    expect((await pockets(sql, shop_id)).NAGAD).toBe(0);
    expect((await ledger.today(owner)).cash_out_paisa).toBe(sale - 20000);
    expect(await line(owner, id)).toBeUndefined();
    expect(await line(owner, id, true)).toMatchObject({ status: "void" });
    const [mine] = (await ledger.listEmployees(owner)).filter((s) => s.id === staff.id);
    expect(mine?.cash_out_paisa).toBe(0);
    const info = await sql<{ status: string }[]>`select t.status from txn_info i join transactions t on t.id = i.txn_id where i.txn_id = ${id}`;
    expect(info[0]?.status).toBe("void");
    await expect(edits.voidEntry(owner, id)).rejects.toThrow("already_void");
    await expect(edits.editEntry(owner, id, { amount_paisa: 100, pocket_id: "CASH", phone: "01711111111", party: "" })).rejects.toThrow("already_void");
    expect((await audits(sql, id)).map((a) => a.action)).toEqual(["void"]);
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("6: staff are refused everything", async () => {
    const { owner, staff } = await seedShop(sql, "e6");
    const id = await syncEntry(owner, { type: "CASH_IN", pocket: "CASH", amount: 500 });
    await expect(edits.editEntry(staff, id, { amount_paisa: 600, pocket_id: "CASH", phone: "01711111111", party: "" })).rejects.toThrow("forbidden");
    await expect(edits.voidEntry(staff, id)).rejects.toThrow("forbidden");
    await expect(edits.entryHistory(staff, "transaction", id)).rejects.toThrow("forbidden");
  });

  it("23: moving to ফার্মেসি needs a party and clears the phone; checks follow BR-13", async () => {
    const { shop_id, owner } = await seedShop(sql, "e23");
    const id = await syncEntry(owner, { type: "CASH_IN", pocket: "BKASH", amount: 9000 });
    await expect(edits.editEntry(owner, id, { amount_paisa: 0, pocket_id: "BKASH", phone: "01711111111", party: "" })).rejects.toThrow("bad_amount");
    await expect(edits.editEntry(owner, id, { amount_paisa: 9000, pocket_id: "SHOP", phone: "01711111111", party: "" })).rejects.toThrow("bad_pocket");
    await expect(edits.editEntry(owner, id, { amount_paisa: 9000, pocket_id: "BKASH", phone: "0171", party: "" })).rejects.toThrow("bad_phone");
    await expect(edits.editEntry(owner, id, { amount_paisa: 9000, pocket_id: "PHARMA", phone: "", party: " " })).rejects.toThrow("bad_party");
    await edits.editEntry(owner, id, { amount_paisa: 9000, pocket_id: "PHARMA", phone: "01711111111", party: "নাপা × ২" });
    const row = await line(owner, id);
    expect(row).toMatchObject({ pocket_id: "PHARMA", phone: "", party: "নাপা × ২" });
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("24: two edits at once both apply in order and are both audited", async () => {
    const { shop_id, owner } = await seedShop(sql, "e24");
    const id = await syncEntry(owner, { type: "CASH_IN", pocket: "CASH", amount: 1000 });
    await Promise.all([
      edits.editEntry(owner, id, { amount_paisa: 2000, pocket_id: "CASH", phone: "01711111111", party: "" }),
      edits.editEntry(owner, id, { amount_paisa: 3000, pocket_id: "BKASH", phone: "01711111111", party: "" }),
    ]);
    const trail = await audits(sql, id);
    expect(trail).toHaveLength(2);
    expect(trail[1]?.before).toMatchObject({ amount_paisa: trail[0]?.after.amount_paisa, pocket_id: trail[0]?.after.pocket_id });
    const total = Object.values(await pockets(sql, shop_id)).reduce((a, b) => a + b, 0);
    expect(total).toBe(Number(trail[1]?.after.amount_paisa));
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("loan money and the opening can't be edited or made বাতিল here", async () => {
    const { owner } = await seedShop(sql, "e7");
    const id = crypto.randomUUID();
    await sql`insert into transactions (id, shop_id, txn_type, amount_paisa, date, status, device_id, created_at) values (${id}, ${owner.shop_id}, 'REPAY_IN', 500, '2026-12-27', 'active', 'd', now())`;
    await expect(edits.editEntry(owner, id, { amount_paisa: 600, pocket_id: "CASH", phone: "01711111111", party: "" })).rejects.toThrow("not_editable");
    await expect(edits.voidEntry(owner, id)).rejects.toThrow("not_editable");
    await expect(edits.voidEntry(owner, crypto.randomUUID())).rejects.toThrow("bad_entry");
  });

  it("an edit keeps the leg's sign: an old ফ্লেক্সিলোড that took money out stays out", async () => {
    const { shop_id, owner } = await seedShop(sql, "e-flexi");
    await fund(owner, "FLEXI", 10000);
    const id = await syncEntry(owner, { type: "FLEXI", pocket: "FLEXI", amount: 3000 });
    await sql`update txn_legs set amount_paisa = -amount_paisa where txn_id = ${id}`;
    expect((await pockets(sql, shop_id)).FLEXI).toBe(7000);
    await edits.editEntry(owner, id, { amount_paisa: 4000, pocket_id: "FLEXI", phone: "01711111111", party: "" });
    expect((await pockets(sql, shop_id)).FLEXI).toBe(6000);
    await edits.voidEntry(owner, id);
    expect((await pockets(sql, shop_id)).FLEXI).toBe(10000);
    expect(await invariants(sql, shop_id)).toEqual([]);
  });
});
