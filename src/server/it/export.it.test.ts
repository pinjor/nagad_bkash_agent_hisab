// @vitest-environment node
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { db, type Sql } from "../db";
import type { Sheet } from "../xlsx";
import { dhakaToday } from "../photos";
import { fund, itDatabase, pockets, seedShop, syncEntry, syncLoan, syncOpening, syncPerson, syncRepay } from "./harness";

const url = await itDatabase("export");

/** The rows of a sheet as objects keyed by its header. */
function table(sheets: Sheet[], name: string) {
  const sheet = sheets.find((s) => s.name === name);
  if (!sheet) throw new Error(`no sheet ${name}`);
  const [head, ...rows] = sheet.rows;
  return rows.map((row) => Object.fromEntries((head ?? []).map((h, i) => [String(h), row[i] ?? null])));
}

describe.skipIf(!url)("owner backup file (ADR-0020)", () => {
  let sql: Sql;
  let exporter: typeof import("../export");
  let edits: typeof import("../edits");
  let khata: typeof import("../khata-edits");
  let ledger: typeof import("../ledger");
  beforeAll(async () => {
    sql = await db();
    exporter = await import("../export");
    edits = await import("../edits");
    khata = await import("../khata-edits");
    ledger = await import("../ledger");
  });
  afterAll(async () => { await sql?.end({ timeout: 1 }); });

  it("holds every row with its state, the balances, and no PIN", async () => {
    const { shop_id, owner, staff } = await seedShop(sql, "x1");
    await sql`update users set pin_note = '9753' where id = ${staff.id}`;
    await syncOpening(owner, { CASH: 100000, BKASH: 50000 });
    const sale = await syncEntry(staff, { type: "CASH_IN", pocket: "BKASH", amount: 12345, info: { name: "রহিম & <ভাই>", phone: "01722222222" } });
    const gone = await syncEntry(owner, { type: "CASH_OUT", pocket: "CASH", amount: 5000 });
    await edits.voidEntry(owner, gone);
    const karim = await syncPerson(owner, "করিম", "01733333333");
    const { loan_id } = await syncLoan(owner, { person_id: karim, direction: "lend", amount: 20000, pocket: "CASH" });
    await syncRepay(owner, { loan_id, direction: "lend", amount: 5000, pocket: "CASH" });
    const jamal = await syncPerson(owner, "জামাল");
    const { loan_id: lost } = await syncLoan(owner, { person_id: jamal, direction: "lend", amount: 1000, pocket: "CASH" });
    await khata.deletePerson(owner, jamal);

    const sheets = await exporter.exportSheets(owner);
    expect(sheets.map((s) => s.name)).toEqual(["সারাংশ", "হিসাব", "মানুষ", "ধার", "ফেরত", "তথ্য", "কর্মচারী", "বদলের ইতিহাস"]);

    const legs = table(sheets, "হিসাব");
    expect(legs.find((r) => r["হিসাব আইডি"] === sale)).toMatchObject({ ধরন: "টাকা ঢুকেছে", পকেট: "বিকাশ", টাকা: 123.45, ফোন: "01711111111", অবস্থা: "চালু", "কে লিখেছে": staff.name });
    expect(legs.find((r) => r["হিসাব আইডি"] === gone)).toMatchObject({ ধরন: "টাকা বের হয়েছে", টাকা: -50, অবস্থা: "বাতিল", "বাতিলের কারণ": "মালিক বাতিল করেছেন" });
    expect(legs.filter((r) => r["ধরন"] === "শুরুর হিসাব")).toHaveLength(2);
    const live = await pockets(sql, shop_id);
    for (const [id, name] of [["CASH", "হাতে নগদ"], ["BKASH", "বিকাশ"]] as const) {
      const sum = legs.filter((r) => r["পকেট"] === name && r["অবস্থা"] === "চালু").reduce((a, r) => a + Number(r["টাকা"]), 0);
      expect(Math.round(sum * 100), `${name} adds up`).toBe(live[id]);
    }
    const summary = sheets.find((s) => s.name === "সারাংশ")!.rows;
    expect(summary).toContainEqual(["হাতে নগদ", live.CASH / 100]);
    expect(summary).toContainEqual(["মোট", Object.values(live).reduce((a, b) => a + b, 0) / 100]);

    expect(table(sheets, "মানুষ")).toEqual(expect.arrayContaining([
      expect.objectContaining({ নাম: "করিম", ফোন: "01733333333", "মুছে ফেলা হয়েছে": "না" }),
      expect.objectContaining({ নাম: "জামাল", "মুছে ফেলা হয়েছে": "হ্যাঁ" }),
    ]));
    const loans = table(sheets, "ধার");
    expect(loans.find((r) => r["ধার আইডি"] === loan_id)).toMatchObject({ মানুষ: "করিম", ধরন: "দিয়েছি", মোট: 200, "ফেরত হয়েছে": 50, বাকি: 150, পকেট: "হাতে নগদ", অবস্থা: "আংশিক" });
    expect(loans.find((r) => r["ধার আইডি"] === lost)).toMatchObject({ অবস্থা: "বাতিল" });
    expect(table(sheets, "ফেরত")).toEqual([expect.objectContaining({ মানুষ: "করিম", "ধার আইডি": loan_id, টাকা: 50, অবস্থা: "চালু" })]);
    expect(table(sheets, "তথ্য")).toEqual([expect.objectContaining({ ফোন: "01722222222", নাম: "রহিম & <ভাই>", "হিসাবের ধরন": "টাকা ঢুকেছে", টাকা: 123.45, "হিসাবের অবস্থা": "চালু", ছবি: 0 })]);
    expect(table(sheets, "কর্মচারী")).toEqual(expect.arrayContaining([
      expect.objectContaining({ নাম: staff.name, ভূমিকা: "কর্মচারী", অবস্থা: "চালু" }),
      expect.objectContaining({ নাম: owner.name, ভূমিকা: "মালিক" }),
    ]));
    const history = table(sheets, "বদলের ইতিহাস");
    expect(history.some((r) => r["কী"] === "হিসাব" && r["কাজ"] === "বাতিল" && r["আইডি"] === gone)).toBe(true);
    expect(history.some((r) => r["কী"] === "মানুষ" && r["আইডি"] === jamal)).toBe(true);

    const cells = sheets.flatMap((s) => s.rows.flat()).map((c) => String(c ?? ""));
    expect(cells.some((c) => c.includes("9753")), "no PIN in the file").toBe(false);
  });

  it("an empty shop still gets every sheet with its header; other shops never show", async () => {
    const busy = await seedShop(sql, "x2");
    await syncEntry(busy.owner, { type: "CASH_IN", pocket: "CASH", amount: 777 });
    const { owner } = await seedShop(sql, "x3");
    const sheets = await exporter.exportSheets(owner);
    for (const sheet of sheets.filter((s) => s.name !== "সারাংশ" && s.name !== "কর্মচারী")) {
      expect(sheet.rows, sheet.name).toHaveLength(1);
    }
    expect(sheets.flatMap((s) => s.rows.flat())).not.toContain(7.77);
  });

  it("the file names the Dhaka day and marks when it was taken; staff can't", async () => {
    const { owner, staff } = await seedShop(sql, "x4");
    expect((await ledger.ownProfile(owner)).last_export_at).toBeNull();
    const file = await exporter.exportFile(owner);
    expect(file.name).toMatch(/^hisab-backup-\d{4}-\d{2}-\d{2}\.xlsx$/);
    expect(Buffer.from(file.bytes).readUInt32LE(0)).toBe(0x04034b50);
    const at = (await ledger.ownProfile(owner)).last_export_at;
    expect(typeof at).toBe("string");
    expect(Math.abs(Date.parse(at as string) - Date.now())).toBeLessThan(60_000);
    expect((await ledger.ownProfile(staff)).last_export_at).toBeNull();
    await expect(exporter.exportSheets(staff)).rejects.toThrow("forbidden");
    await expect(exporter.exportFile(staff)).rejects.toThrow("forbidden");
  });

  describe("a chosen period (ADR-0023)", () => {
    const OLD = "2026-11-01";
    const cell = (sheets: Sheet[], name: string, key: string) => table(sheets, name).map((r) => r[key]);
    const summary = (sheets: Sheet[]) => Object.fromEntries((sheets.find((s) => s.name === "সারাংশ")?.rows ?? []).map((r) => [String(r[0]), r[1]]));

    async function shopWithOldAndNew(tag: string) {
      const { shop_id, owner, staff } = await seedShop(sql, tag);
      await fund(owner, "CASH", 100000);
      const old = await syncEntry(staff, { type: "CASH_IN", pocket: "BKASH", amount: 1000, info: { name: "পুরনো", phone: "01722222222" } });
      const karim = await syncPerson(owner, "করিম");
      const { loan_id: oldLoan } = await syncLoan(owner, { person_id: karim, direction: "lend", amount: 500, pocket: "CASH" });
      await syncRepay(owner, { loan_id: oldLoan, direction: "lend", amount: 100, pocket: "CASH" });
      await edits.voidEntry(owner, old);
      const at = `${OLD}T06:00:00Z`;
      await sql`update transactions set date = ${OLD}, created_at = ${at} where shop_id = ${shop_id}`;
      await sql`update loans set opened_at = ${at} where shop_id = ${shop_id}`;
      await sql`update loan_events set at = ${at} where shop_id = ${shop_id}`;
      await sql`update ledger_edits set at = ${at} where shop_id = ${shop_id}`;
      await sql`update people set created_at = ${at} where shop_id = ${shop_id}`;
      const fresh = await syncEntry(staff, { type: "CASH_IN", pocket: "BKASH", amount: 2000, info: { name: "নতুন", phone: "01733333333" } });
      const { loan_id: newLoan } = await syncLoan(owner, { person_id: karim, direction: "lend", amount: 700, pocket: "CASH" });
      return { shop_id, owner, old, fresh, oldLoan, newLoan };
    }

    it("holds only the period's entries, loans, repayments, তথ্য and changes, but every person", async () => {
      const { owner, old, fresh, oldLoan, newLoan } = await shopWithOldAndNew("p1");
      const today = dhakaToday();
      const now = await exporter.exportSheets(owner, { from: today, to: today });
      expect(cell(now, "হিসাব", "হিসাব আইডি")).toContain(fresh);
      expect(cell(now, "হিসাব", "হিসাব আইডি")).not.toContain(old);
      expect(cell(now, "তথ্য", "নাম")).toEqual(["নতুন"]);
      expect(cell(now, "ধার", "ধার আইডি")).toEqual([newLoan]);
      expect(table(now, "ফেরত")).toEqual([]);
      expect(table(now, "বদলের ইতিহাস")).toEqual([]);
      expect(cell(now, "মানুষ", "নাম")).toContain("করিম");
      expect(summary(now)["সময়কাল"]).toBe(`${today} থেকে ${today}`);

      const then = await exporter.exportSheets(owner, { from: OLD, to: OLD });
      expect(cell(then, "হিসাব", "হিসাব আইডি")).toContain(old);
      expect(cell(then, "হিসাব", "হিসাব আইডি")).not.toContain(fresh);
      expect(cell(then, "ধার", "ধার আইডি")).toEqual([oldLoan]);
      expect(table(then, "ফেরত")).toHaveLength(1);
      expect(table(then, "বদলের ইতিহাস").length).toBeGreaterThan(0);
    });

    it("names the file by the period and leaves last_export_at alone; all time says সব সময়", async () => {
      const { owner } = await shopWithOldAndNew("p2");
      const file = await exporter.exportFile(owner, { from: OLD, to: "2026-11-30" });
      expect(file.name).toBe(`hisab-backup-${OLD}-to-2026-11-30.xlsx`);
      expect((await ledger.ownProfile(owner)).last_export_at).toBeNull();
      expect(summary(await exporter.exportSheets(owner))["সময়কাল"]).toBe("সব সময়");
    });

    it("a period needs both ends, real dates, start not after end", () => {
      expect(exporter.exportRange(null, null)).toBeUndefined();
      expect(exporter.exportRange("2026-12-01", "2026-12-07")).toEqual({ from: "2026-12-01", to: "2026-12-07" });
      for (const [from, to] of [["2026-12-01", null], [null, "2026-12-01"], ["x", "y"], ["2026-02-30", "2026-03-01"], ["2026-12-02", "2026-12-01"]] as const) {
        expect(() => exporter.exportRange(from, to)).toThrow("bad_range");
      }
    });
  });
});
