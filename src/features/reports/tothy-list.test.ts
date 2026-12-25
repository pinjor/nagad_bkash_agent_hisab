import { describe, expect, it } from "vitest";
import { mergeInfo, rowBadges, type InfoRecord } from "@/features/reports/tothy-list";

const rec = (txn_id: string, created_at: number, over: Partial<InfoRecord> = {}): InfoRecord => ({
  txn_id, created_at, date: "2026-12-25", txn_type: "CASH_IN", amount_paisa: 10000, pocket_id: "BKASH", status: "active",
  phone: "01722222222", name: "করিম", address: "", remarks: "", writer: "লিটন", photo_count: 0, ...over,
});

describe("তথ্য list", () => {
  it("mergeInfo puts pending rows first and drops a pending row the server already has", () => {
    const server = [rec("s1", 10), rec("p2", 30), rec("s3", 20)];
    const pending = [rec("p1", 5, { pending: true }), rec("p2", 30, { pending: true }), rec("p3", 40, { pending: true })];
    expect(mergeInfo(server, pending).map((r) => r.txn_id)).toEqual(["p3", "p1", "p2", "s3", "s1"]);
    expect(mergeInfo(server, pending).find((r) => r.txn_id === "p2")?.pending).toBeUndefined();
  });

  it("row badges: বাতিল for a void record, ফোনে আছে for a pending one, ছবি পাঠানো বাকি when its phone has photos waiting", () => {
    const waiting = new Set(["01733333333"]);
    expect(rowBadges(rec("a", 1, { status: "void" }), waiting)).toEqual(["বাতিল"]);
    expect(rowBadges(rec("b", 1, { pending: true }), waiting)).toEqual(["ফোনে আছে"]);
    expect(rowBadges(rec("c", 1, { phone: "01733333333" }), waiting)).toEqual(["ছবি পাঠানো বাকি"]);
    expect(rowBadges(rec("d", 1), waiting)).toEqual([]);
  });
});
