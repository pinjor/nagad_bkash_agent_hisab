// @vitest-environment node
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { db, type Sql } from "../db";
import { fund, itDatabase, seedShop } from "./harness";

const url = await itDatabase("reads");
const day = () => new Date(Date.now() + 6 * 3600_000).toISOString().slice(0, 10);

describe.skipIf(!url)("reads skip বাতিল loans, repayments and deleted people (I6, I7)", () => {
  let sql: Sql;
  let ledger: typeof import("../ledger");
  let apply: typeof import("../sync-apply").applySync;
  beforeAll(async () => {
    sql = await db();
    ledger = await import("../ledger");
    apply = (await import("../sync-apply")).applySync;
  });
  afterAll(async () => { await sql?.end({ timeout: 1 }); });

  it("balances, people, loans, today's repayments and staff stats", async () => {
    const { owner, staff } = await seedShop(sql, "r1");
    await fund(owner, "CASH", 100000);
    const personId = crypto.randomUUID();
    const goneId = crypto.randomUUID();
    const at = Date.now();
    const mk = (loanId: string, person: string, amount: number, t: number) => ({
      loan: { id: loanId, person_id: person, direction: "lend" as const, principal_paisa: amount, pocket_id: "CASH", opened_at: t, due_at: null },
      event: { id: crypto.randomUUID(), loan_id: loanId, type: "open" as const, amount_paisa: amount, at: t },
      txn: { id: crypto.randomUUID(), txn_type: "LEND", amount_paisa: amount, date: day(), status: "active" as const, created_at: t, loan_id: loanId },
    });
    const keep = mk(crypto.randomUUID(), personId, 10000, at);
    const drop = mk(crypto.randomUUID(), goneId, 20000, at + 1);
    const body = {
      device_id: "p", people: [{ id: personId, name: "করিম", created_at: at }, { id: goneId, name: "রহিম", created_at: at }],
      loans: [keep.loan, drop.loan], loan_events: [keep.event, drop.event], transactions: [keep.txn, drop.txn],
      legs: [keep, drop].map((x) => ({ id: crypto.randomUUID(), txn_id: x.txn.id, pocket_id: "CASH", amount_paisa: -x.loan.principal_paisa })), txn_info: [],
    };
    expect((await apply(staff, body)).rejected).toEqual([]);
    const repayAt = Date.now() + 5;
    const repay = { id: crypto.randomUUID(), loan_id: keep.loan.id, type: "repayment" as const, amount_paisa: 3000, at: repayAt };
    const repayTxn = { id: crypto.randomUUID(), txn_type: "REPAY_IN", amount_paisa: 3000, date: day(), status: "active" as const, created_at: repayAt, loan_event_id: repay.id };
    expect((await apply(owner, { device_id: "p", people: [], loans: [], loan_events: [repay], transactions: [repayTxn], legs: [{ id: crypto.randomUUID(), txn_id: repayTxn.id, pocket_id: "CASH", amount_paisa: 3000 }], txn_info: [] })).rejected).toEqual([]);

    // what Part B's voidRepayment / deletePerson will do, written directly here
    await sql`update loan_events set voided_at = now() where id = ${repay.id}`;
    await sql`update transactions set status = 'void' where loan_event_id = ${repay.id}`;
    await sql`update loans set status = 'open' where id = ${keep.loan.id}`;
    await sql`update loans set voided_at = now() where id = ${drop.loan.id}`;
    await sql`update transactions set status = 'void' where loan_id = ${drop.loan.id}`;
    await sql`update people set deleted_at = now() where id = ${goneId}`;

    const balances = await ledger.balances(owner);
    expect(balances.lend_open).toBe(10000);
    expect(balances.lend_count).toBe(1);
    expect(((await ledger.people(owner)) as unknown as { id: string }[]).map((p) => p.id)).toEqual([personId]);
    const loans = (await ledger.loans(owner)) as unknown as { id: string; remaining_paisa: number; events: { type: string }[] }[];
    expect(loans.map((l) => l.id)).toEqual([keep.loan.id]);
    expect(loans[0]?.remaining_paisa).toBe(10000);
    expect(loans[0]?.events.map((e) => e.type)).toEqual(["open"]);
    expect((await ledger.report(owner)).repayments).toEqual([]);
    const [mine] = (await ledger.listEmployees(owner)).filter((s) => s.id === staff.id);
    expect(mine).toMatchObject({ lend_count: 1, person_count: 1 });
    expect(mine?.activity.filter((a) => a.kind === "loan")).toHaveLength(1);
    expect(mine?.activity.filter((a) => a.kind === "person").map((a) => a.detail)).toEqual(["করিম"]);
  });
});
