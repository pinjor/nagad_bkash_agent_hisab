// @vitest-environment node
// The backup file in the downloader's language (ADR-0026).
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { db, type Sql } from "../db";
import type { Sheet } from "../xlsx";
import { dhakaToday } from "../photos";
import { itDatabase, seedShop, syncEntry, syncLoan, syncOpening, syncPerson } from "./harness";

const url = await itDatabase("export_en");

function table(sheets: Sheet[], name: string) {
  const sheet = sheets.find((s) => s.name === name);
  if (!sheet) throw new Error(`no sheet ${name}`);
  const [head, ...rows] = sheet.rows;
  return rows.map((row) => Object.fromEntries((head ?? []).map((h, i) => [String(h), row[i] ?? null])));
}

/** Sheet names and header rows: what a language decides. */
const heads = (sheets: Sheet[]) => sheets.map((s) => [s.name, s.rows[0], s.name === "সারাংশ" || s.name === "Summary" ? s.rows.map((r) => r[0]) : []]);

const TODAY_BN = [
  ["সারাংশ", ["বিষয়", "মান"]],
  ["হিসাব", ["তারিখ", "সময়", "ধরন", "পকেট", "টাকা", "ফোন", "নাম / বিবরণ", "অবস্থা", "বাতিলের কারণ", "এডিট হয়েছে", "কে লিখেছে", "হিসাব আইডি"]],
  ["মানুষ", ["নাম", "ফোন", "কবে যোগ", "কে যোগ করেছে", "মুছে ফেলা হয়েছে"]],
  ["ধার", ["মানুষ", "ধরন", "মোট", "ফেরত হয়েছে", "বাকি", "পকেট", "কবে খোলা", "কবে ফেরত আশা", "অবস্থা", "কে লিখেছে", "ধার আইডি"]],
  ["ফেরত", ["মানুষ", "ধার আইডি", "টাকা", "কখন", "কে", "অবস্থা", "ফেরত আইডি"]],
  ["তথ্য", ["তারিখ", "ফোন", "নাম", "ঠিকানা", "মন্তব্য", "হিসাবের ধরন", "টাকা", "হিসাবের অবস্থা", "ছবি", "কে লিখেছে"]],
  ["কর্মচারী", ["নাম", "ফোন", "ভূমিকা", "অবস্থা"]],
  ["বদলের ইতিহাস", ["কখন", "কে", "কী", "কাজ", "আগে", "পরে", "আইডি"]],
];
const SUMMARY_BN = ["বিষয়", "দোকান", "ফাইল তৈরির সময়", "সময়কাল", "হাতে নগদ", "বিকাশ", "নগদ", "রকেট", "ফ্লেক্সিলোড", "ফার্মেসি", "মোবাইল", "মোট",
  "হিসাব: সারি", "মানুষ: সারি", "ধার: সারি", "ফেরত: সারি", "তথ্য: সারি", "কর্মচারী: সারি", "বদলের ইতিহাস: সারি", "নোট", "নোট"];

describe.skipIf(!url)("backup file in the downloader's language (ADR-0026)", () => {
  let sql: Sql;
  let exporter: typeof import("../export");
  beforeAll(async () => {
    sql = await db();
    exporter = await import("../export");
  });
  afterAll(async () => { await sql?.end({ timeout: 1 }); });

  it("an owner who chose English gets English sheets, headings, pockets and roles; the file name is unchanged", async () => {
    const { shop_id, owner, staff } = await seedShop(sql, "e1");
    await sql`update users set lang = 'en' where id = ${owner.id}`;
    const helper = crypto.randomUUID();
    await sql`insert into users (id, shop_id, name, role, pin_hash, pin_salt) values (${helper}, ${shop_id}, 'সুমন e1', 'admin', 'x', 'x')`;
    await syncOpening(owner, { CASH: 100000 });
    const sale = await syncEntry(staff, { type: "CASH_IN", pocket: "BKASH", amount: 12345 });
    const karim = await syncPerson(owner, "করিম");
    const { loan_id } = await syncLoan(owner, { person_id: karim, direction: "lend", amount: 20000, pocket: "CASH" });

    const sheets = await exporter.exportSheets(owner);
    expect(sheets.map((s) => s.name)).toEqual(["Summary", "Entries", "People", "Loans", "Repayments", "Info", "Staff", "Change history"]);
    expect(table(sheets, "Entries").find((r) => r["Entry ID"] === sale)).toMatchObject({ Type: "Cash in", Pocket: "bKash", Amount: 123.45, Status: "Active", Edited: "No", Date: dhakaToday() });
    expect(table(sheets, "Loans").find((r) => r["Loan ID"] === loan_id)).toMatchObject({ Person: "করিম", Type: "Lent", Pocket: "Cash", Status: "Open" });
    expect(table(sheets, "Staff")).toEqual(expect.arrayContaining([
      expect.objectContaining({ Name: owner.name, Role: "Owner", Status: "Active" }),
      expect.objectContaining({ Name: "সুমন e1", Role: "Admin" }),
      expect.objectContaining({ Name: staff.name, Role: "Staff" }),
    ]));
    const summary = sheets[0]!.rows;
    expect(summary).toContainEqual(["Cash", 800]);
    expect(summary).toContainEqual(["Period", "All time"]);
    expect(summary).toContainEqual(["Entries: rows", 3]);
    const ranged = await exporter.exportSheets(owner, { from: "2026-12-01", to: "2026-12-31" });
    expect(ranged[0]!.rows).toContainEqual(["Period", "2026-12-01 to 2026-12-31"]);

    const cells = [...sheets.flatMap((s) => [s.name, ...(s.rows[0] ?? [])]), ...summary.map((r) => r[0])].map((c) => String(c ?? ""));
    expect(cells.filter((c) => /[\u0980-\u09FF]/.test(c)), "no Bangla label left").toEqual([]);

    expect((await exporter.exportFile(owner)).name).toMatch(/^hisab-backup-\d{4}-\d{2}-\d{2}\.xlsx$/);
    expect((await exporter.exportFile(owner, { from: "2026-12-01", to: "2026-12-31" })).name).toBe("hisab-backup-2026-12-01-to-2026-12-31.xlsx");
  });

  it("an owner with Bangla, Bangla with English digits, or no choice gets today's sheet names and headings", async () => {
    for (const [tag, lang] of [["b1", null], ["b2", "bn"], ["b3", "bn-en"]] as const) {
      const { owner } = await seedShop(sql, tag);
      await sql`update users set lang = ${lang} where id = ${owner.id}`;
      await syncEntry(owner, { type: "CASH_IN", pocket: "CASH", amount: 100 });
      const got = heads(await exporter.exportSheets(owner));
      expect(got.map(([name, head]) => [name, head]), String(lang)).toEqual(TODAY_BN);
      expect(got[0]![2], String(lang)).toEqual(SUMMARY_BN);
      const sheets = await exporter.exportSheets(owner);
      expect(sheets[0]!.rows).toContainEqual(["সময়কাল", "সব সময়"]);
      expect(table(sheets, "হিসাব")[0]).toMatchObject({ ধরন: "টাকা ঢুকেছে", পকেট: "হাতে নগদ", অবস্থা: "চালু", "এডিট হয়েছে": "না", তারিখ: dhakaToday() });
    }
  });
});
