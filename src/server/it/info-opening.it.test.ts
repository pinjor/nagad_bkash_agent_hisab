// @vitest-environment node
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { db, type Sql } from "../db";
import { audits, fund, invariants, itDatabase, pockets, seedShop, syncEntry, syncOpening } from "./harness";

const url = await itDatabase("info_opening");

describe.skipIf(!url)("তথ্য and শুরুর হিসাব: owner edit (ADR-0019, sequences 21–22)", () => {
  let sql: Sql;
  let edits: typeof import("../info-opening-edits");
  let info: typeof import("../info");
  let entries: typeof import("../edits");
  beforeAll(async () => {
    sql = await db();
    edits = await import("../info-opening-edits");
    info = await import("../info");
    entries = await import("../edits");
  });
  afterAll(async () => { await sql?.end({ timeout: 1 }); });

  const record = async (owner: Parameters<typeof info.listInfo>[0], txn_id: string) =>
    (await info.listInfo(owner, {})).records.find((r) => r.txn_id === txn_id);

  it("21: a তথ্য edit shows in the list and the phone lookup, with an audit row", async () => {
    const { owner } = await seedShop(sql, "i21");
    const txn = await syncEntry(owner, { type: "CASH_IN", pocket: "BKASH", amount: 50000, info: { name: "রহিম", phone: "01722222222" } });
    const done = await edits.editInfo(owner, txn, { name: " রহিম উদ্দিন ", address: "বাজার রোড", remarks: "নিয়মিত" });
    expect(done).toMatchObject({ txn_id: txn, name: "রহিম উদ্দিন", address: "বাজার রোড", remarks: "নিয়মিত", phone: "01722222222" });
    expect(await record(owner, txn)).toMatchObject({ name: "রহিম উদ্দিন", address: "বাজার রোড", remarks: "নিয়মিত", phone: "01722222222" });
    expect(await info.customerByPhone(owner, "01722222222")).toMatchObject({ found: true, name: "রহিম উদ্দিন", address: "বাজার রোড" });
    const trail = await audits(sql, txn);
    expect(trail).toHaveLength(1);
    expect(trail[0]).toMatchObject({ entity: "txn_info", action: "edit", before: { name: "রহিম", address: "", remarks: "" }, after: { name: "রহিম উদ্দিন", address: "বাজার রোড", remarks: "নিয়মিত" } });
  });

  it("21b: names, lengths, missing records, বাতিল entries and staff are refused", async () => {
    const { owner, staff } = await seedShop(sql, "i21b");
    const txn = await syncEntry(owner, { type: "CASH_IN", pocket: "CASH", amount: 1000, info: { name: "রহিম", phone: "01722222222" } });
    await expect(edits.editInfo(owner, txn, { name: "  ", address: "", remarks: "" })).rejects.toThrow("bad_name");
    await expect(edits.editInfo(owner, txn, { name: "ক".repeat(81), address: "", remarks: "" })).rejects.toThrow("bad_name");
    await expect(edits.editInfo(owner, txn, { name: "রহিম", address: "ক".repeat(201), remarks: "" })).rejects.toThrow("bad_address");
    await expect(edits.editInfo(owner, txn, { name: "রহিম", address: "", remarks: "ক".repeat(301) })).rejects.toThrow("bad_remarks");
    await expect(edits.editInfo(staff, txn, { name: "রহিম", address: "", remarks: "" })).rejects.toThrow("forbidden");
    const plain = await syncEntry(owner, { type: "CASH_IN", pocket: "CASH", amount: 1000 });
    await expect(edits.editInfo(owner, plain, { name: "রহিম", address: "", remarks: "" })).rejects.toThrow("bad_info");
    await entries.voidEntry(owner, txn);
    await expect(edits.editInfo(owner, txn, { name: "করিম", address: "", remarks: "" })).rejects.toThrow("already_void");
    const other = await seedShop(sql, "i21c");
    const theirs = await syncEntry(other.owner, { type: "CASH_IN", pocket: "CASH", amount: 1000, info: { name: "রহিম", phone: "01722222222" } });
    await expect(edits.editInfo(owner, theirs, { name: "করিম", address: "", remarks: "" })).rejects.toThrow("bad_info");
    expect((await audits(sql, theirs))).toHaveLength(0);
  });

  it("22: an opening edit raises বিকাশ and lowers নগদ; the pockets follow", async () => {
    const { shop_id, owner } = await seedShop(sql, "o22");
    const id = await syncOpening(owner, { CASH: 100000, BKASH: 50000, NAGAD: 30000 });
    expect(await edits.openingOf(owner)).toEqual({ id, pockets: { CASH: 100000, BKASH: 50000, NAGAD: 30000 } });
    const done = await edits.editOpening(owner, { pockets: { BKASH: 80000, NAGAD: 10000 } });
    expect(done).toEqual({ id, pockets: { CASH: 100000, BKASH: 80000, NAGAD: 10000 }, amount_paisa: 190000 });
    expect(await pockets(sql, shop_id)).toMatchObject({ CASH: 100000, BKASH: 80000, NAGAD: 10000 });
    const [row] = await sql<{ amount_paisa: string }[]>`select amount_paisa::text from transactions where id = ${id}`;
    expect(Number(row?.amount_paisa)).toBe(190000);
    const trail = await audits(sql, id);
    expect(trail).toHaveLength(1);
    expect(trail[0]).toMatchObject({ entity: "opening", action: "edit", before: { pockets: { BKASH: 50000, NAGAD: 30000 } }, after: { pockets: { BKASH: 80000, NAGAD: 10000 } } });
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("22b: a pocket with no opening leg can be added; zero keeps the leg", async () => {
    const { shop_id, owner } = await seedShop(sql, "o22b");
    const id = await syncOpening(owner, { CASH: 100000 });
    await edits.editOpening(owner, { pockets: { ROCKET: 20000, CASH: 0 } });
    expect(await pockets(sql, shop_id)).toMatchObject({ CASH: 0, ROCKET: 20000 });
    expect(await edits.openingOf(owner)).toEqual({ id, pockets: { CASH: 0, ROCKET: 20000 } });
    const same = await edits.editOpening(owner, { pockets: { CASH: 0, ROCKET: 20000, NAGAD: 0 } });
    expect(same.pockets).toEqual({ CASH: 0, ROCKET: 20000 });
    expect(await audits(sql, id)).toHaveLength(1);
  });

  it("22c: lowering below what the money already spent allows is over_balance and changes nothing", async () => {
    const { shop_id, owner } = await seedShop(sql, "o22c");
    await syncOpening(owner, { CASH: 100000 });
    await syncEntry(owner, { type: "CASH_OUT", pocket: "CASH", amount: 90000 });
    await expect(edits.editOpening(owner, { pockets: { CASH: 5000 } })).rejects.toThrow("over_balance");
    expect(await pockets(sql, shop_id)).toMatchObject({ CASH: 10000 });
    await edits.editOpening(owner, { pockets: { CASH: 90000 } });
    expect(await pockets(sql, shop_id)).toMatchObject({ CASH: 0 });
  });

  it("22d: bad input, no opening, a বাতিল opening and staff are refused", async () => {
    const { owner, staff } = await seedShop(sql, "o22d");
    await fund(owner, "CASH", 1000);
    expect(await edits.openingOf(owner)).toEqual({ id: null, pockets: {} });
    await expect(edits.editOpening(owner, { pockets: { CASH: 100 } })).rejects.toThrow("bad_opening");
    const id = await syncOpening(owner, { CASH: 100000 });
    await expect(edits.editOpening(owner, { pockets: { CASH: -1 } })).rejects.toThrow("bad_amount");
    await expect(edits.editOpening(owner, { pockets: { CASH: 1.5 } })).rejects.toThrow("bad_amount");
    await expect(edits.editOpening(owner, { pockets: { GOLD: 100 } })).rejects.toThrow("bad_pocket");
    await expect(edits.editOpening(owner, { pockets: {} })).rejects.toThrow("bad_amount");
    await expect(edits.editOpening(owner, { pockets: "x" as never })).rejects.toThrow("bad_amount");
    await expect(edits.editOpening(staff, { pockets: { CASH: 100 } })).rejects.toThrow("forbidden");
    await expect(edits.openingOf(staff)).rejects.toThrow("forbidden");
    await entries.voidAny(owner, id);
    await expect(edits.editOpening(owner, { pockets: { CASH: 100 } })).rejects.toThrow("bad_opening");
    expect(await audits(sql, id)).toHaveLength(1); // only the undo
  });
});
