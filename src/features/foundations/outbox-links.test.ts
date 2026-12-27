import "fake-indexeddb/auto";
import { beforeEach, describe, expect, it } from "vitest";
import { db, queueLoan, queuePerson, queueRepayment } from "@/features/foundations/db";
import { buildOutbox } from "@/features/foundations/sync";

describe("outbox links (ADR-0017)", () => {
  beforeEach(async () => {
    await Promise.all([db.transactions.clear(), db.txn_legs.clear(), db.people.clear(), db.loans.clear(), db.loan_events.clear()]);
  });

  it("a loan's money entry carries loan_id", async () => {
    const person = await queuePerson("রহিম", "01711111111");
    const loan = await queueLoan({ person_id: person, direction: "lend", principal_paisa: 5000, pocket_id: "CASH" });
    const body = await buildOutbox();
    const money = body.transactions.find((txn) => txn.txn_type === "LEND");
    expect(money?.loan_id).toBe(loan);
    expect(money?.loan_event_id).toBeUndefined();
  });

  it("a repayment's money entry carries loan_event_id", async () => {
    const person = await queuePerson("করিম", "01722222222");
    const loan = await queueLoan({ person_id: person, direction: "borrow", principal_paisa: 5000, pocket_id: "BKASH" });
    await queueRepayment({ loan_id: loan, amount_paisa: 2000, pocket_id: "BKASH", direction: "borrow" });
    const body = await buildOutbox();
    const event = body.loan_events.find((row) => row.type === "repayment");
    const money = body.transactions.find((txn) => txn.txn_type === "REPAY_OUT");
    expect(event).toBeDefined();
    expect(money?.loan_event_id).toBe(event?.id);
    expect(money?.loan_id).toBeUndefined();
  });

  it("a plain entry carries neither", async () => {
    await db.transactions.add({ id: crypto.randomUUID(), txn_type: "CASH_IN", amount_paisa: 100, date: "2026-12-27", created_at: 1, updated_at: 1, device_id: "d", synced: false, version: 1, deleted: false, status: "active" });
    const [money] = (await buildOutbox()).transactions;
    expect(money).not.toHaveProperty("loan_id");
    expect(money).not.toHaveProperty("loan_event_id");
  });
});
