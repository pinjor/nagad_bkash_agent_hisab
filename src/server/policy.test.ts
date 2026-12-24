import { describe, expect, it } from "vitest";
import { reviewSync, type SyncBody } from "./policy";

const base: SyncBody = {
  device_id: "phone",
  transactions: [{ id: "t1", txn_type: "CASH_IN", amount_paisa: 5000, date: "2026-11-17", status: "active", created_at: 1 }],
  legs: [{ id: "l1", txn_id: "t1", pocket_id: "CASH", amount_paisa: 5000 }],
  people: [],
  loans: [],
  loan_events: [],
};

describe("sync policy", () => {
  it("lets an employee add cash and blocks repayment", () => {
    const result = reviewSync("employee", {
      ...base,
      transactions: [...base.transactions, { id: "t2", txn_type: "REPAY_IN", amount_paisa: 100, date: "2026-11-17", status: "active", created_at: 2 }, { id: "t3", txn_type: "OPENING", amount_paisa: 100, date: "2026-11-17", status: "active", created_at: 3 }],
      loan_events: [{ id: "e1", loan_id: "loan", type: "repayment", amount_paisa: 100, at: 4 }],
    });
    expect(result.accept.transactions.map((txn) => txn.id)).toEqual(["t1"]);
    expect(result.rejected.map((row) => row.reason)).toEqual(["admin_only", "admin_only", "admin_only"]);
  });

  it("lets an admin void and replay the same add", () => {
    const once = reviewSync("admin", base);
    const twice = reviewSync("admin", base);
    expect(once.accept.transactions).toHaveLength(1);
    expect(twice.accept.transactions[0].id).toBe("t1");
    const voided = reviewSync("admin", { ...base, transactions: [{ ...base.transactions[0], status: "void", void_reason: "ফিরিয়ে নিন" }] });
    expect(voided.voids).toHaveLength(1);
    expect(voided.accept.transactions).toHaveLength(0);
  });
});

describe("txn_info review", () => {
  const info = { txn_id: "t1", phone: "০১৭১১১১১১১১", name: "  করিম  ", address: "ঢ".repeat(250), remarks: "ম".repeat(400), created_at: 1 };

  it("accepts info for an accepted CASH_IN and trims fields", () => {
    const result = reviewSync("employee", { ...base, txn_info: [info] });
    expect(result.accept.txn_info).toEqual([{ txn_id: "t1", phone: "01711111111", name: "করিম", address: "ঢ".repeat(200), remarks: "ম".repeat(300), created_at: 1 }]);
    expect(result.rejected).toEqual([]);
  });

  it("refuses info whose transaction is refused", () => {
    const result = reviewSync("employee", {
      ...base,
      transactions: [{ id: "t2", txn_type: "REPAY_IN", amount_paisa: 100, date: "2026-11-17", status: "active", created_at: 2 }],
      legs: [],
      txn_info: [{ ...info, txn_id: "t2" }],
    });
    expect(result.accept.txn_info).toEqual([]);
    expect(result.rejected).toContainEqual({ id: "t2", reason: "bad_info" });
  });

  it("refuses info for LEND, a missing txn, a bad phone, or an empty name", () => {
    const lend = { id: "t4", txn_type: "LEND", amount_paisa: 100, date: "2026-11-17", status: "active" as const, created_at: 4, party: "করিম" };
    const result = reviewSync("admin", {
      ...base,
      transactions: [...base.transactions, lend],
      txn_info: [{ ...info, txn_id: "t4" }, { ...info, txn_id: "nope" }, { ...info, phone: "12345" }, { ...info, name: "   " }],
    });
    expect(result.accept.txn_info).toEqual([]);
    expect(result.rejected).toEqual([
      { id: "t4", reason: "bad_info" },
      { id: "nope", reason: "bad_info" },
      { id: "t1", reason: "bad_info" },
      { id: "t1", reason: "bad_info" },
    ]);
  });

  it("a body without txn_info reviews exactly as before", () => {
    const result = reviewSync("admin", base);
    expect(result.accept.txn_info).toEqual([]);
    expect(result.accept.transactions.map((t) => t.id)).toEqual(["t1"]);
    expect(result.accept.legs.map((l) => l.id)).toEqual(["l1"]);
    expect(result.rejected).toEqual([]);
  });
});
