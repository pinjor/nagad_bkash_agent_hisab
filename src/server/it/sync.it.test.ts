// @vitest-environment node
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import type { SessionUser } from "../auth";
import { db, type Sql } from "../db";
import type { SyncBody } from "../policy";
import { fund, invariants, itDatabase, pockets, seedShop } from "./harness";

const url = await itDatabase("sync");
const day = () => new Date(Date.now() + 6 * 3600_000).toISOString().slice(0, 10);
const empty = (): SyncBody => ({ device_id: "phone", transactions: [], legs: [], people: [], loans: [], loan_events: [], txn_info: [] });

/** A নতুন ধার exactly as a client writes it: loan, open event, LEND/BORROW entry and its leg, one clock reading. */
function loanRows(input: { person_id: string; direction: "lend" | "borrow"; amount: number; pocket?: string; links?: boolean; party?: string }) {
  const at = Date.now() + Math.floor(Math.random() * 100000);
  const loan = { id: crypto.randomUUID(), person_id: input.person_id, direction: input.direction, principal_paisa: input.amount, pocket_id: input.pocket ?? "CASH", opened_at: at, due_at: null };
  const event = { id: crypto.randomUUID(), loan_id: loan.id, type: "open" as const, amount_paisa: input.amount, at };
  const txn = { id: crypto.randomUUID(), txn_type: input.direction === "lend" ? "LEND" : "BORROW", amount_paisa: input.amount, date: day(), status: "active" as const, created_at: at, party: input.party ?? "পুরনো নাম", ...(input.links === false ? {} : { loan_id: loan.id }) };
  const leg = { id: crypto.randomUUID(), txn_id: txn.id, pocket_id: loan.pocket_id, amount_paisa: input.direction === "lend" ? -input.amount : input.amount };
  return { loan, event, txn, leg };
}

/** A ফেরত as a client writes it: repayment event, REPAY entry and its leg. */
function repayRows(input: { loan_id: string; direction: "lend" | "borrow"; amount: number; pocket?: string; links?: boolean }) {
  const at = Date.now() + Math.floor(Math.random() * 100000);
  const event = { id: crypto.randomUUID(), loan_id: input.loan_id, type: "repayment" as const, amount_paisa: input.amount, at };
  const txn = { id: crypto.randomUUID(), txn_type: input.direction === "lend" ? "REPAY_IN" : "REPAY_OUT", amount_paisa: input.amount, date: day(), status: "active" as const, created_at: at, party: "পুরনো নাম", ...(input.links === false ? {} : { loan_event_id: event.id }) };
  const leg = { id: crypto.randomUUID(), txn_id: txn.id, pocket_id: input.pocket ?? "CASH", amount_paisa: input.direction === "lend" ? input.amount : -input.amount };
  return { event, txn, leg };
}

function batch(parts: { loan?: object; event: object; txn: object; leg: object }[], people: SyncBody["people"] = []): SyncBody {
  const body = empty();
  body.people = people;
  for (const part of parts) {
    if (part.loan) body.loans.push(part.loan as SyncBody["loans"][number]);
    body.loan_events.push(part.event as SyncBody["loan_events"][number]);
    body.transactions.push(part.txn as SyncBody["transactions"][number]);
    body.legs.push(part.leg as SyncBody["legs"][number]);
  }
  return body;
}

describe.skipIf(!url)("sync bundles (ADR-0017, sequences 14–19)", () => {
  let sql: Sql;
  let apply: typeof import("../sync-apply").applySync;
  beforeAll(async () => {
    sql = await db();
    apply = (await import("../sync-apply")).applySync;
  });
  afterAll(async () => { await sql?.end({ timeout: 1 }); });

  async function person(actor: SessionUser, name = "করিম") {
    const id = crypto.randomUUID();
    const result = await apply(actor, { ...empty(), people: [{ id, name, created_at: Date.now() }] });
    expect(result.accepted.people).toContain(id);
    return id;
  }

  for (const links of [true, false]) {
    const who = links ? "new client" : "old client (18)";

    it(`${who}: a loan with a new person is accepted together, party is the person's name`, async () => {
      const { shop_id, staff } = await seedShop(sql, `n${links}`);
      await fund(staff, "CASH", 100000);
      const personId = crypto.randomUUID();
      const rows = loanRows({ person_id: personId, direction: "lend", amount: 30000, links });
      const result = await apply(staff, batch([rows], [{ id: personId, name: "রহিম", created_at: Date.now() }]));
      expect(result.rejected).toEqual([]);
      expect(result.accepted.loans).toEqual([rows.loan.id]);
      expect(result.accepted.transactions).toEqual([rows.txn.id]);
      const [txn] = await sql<{ loan_id: string; party: string }[]>`select loan_id, party from transactions where id = ${rows.txn.id}`;
      expect(txn).toEqual({ loan_id: rows.loan.id, party: "রহিম" });
      expect((await pockets(sql, shop_id)).CASH).toBe(70000);
      expect(await invariants(sql, shop_id)).toEqual([]);
    });

    it(`${who} 14: a loan for a person the owner deleted is stored বাতিল and accepted`, async () => {
      const { shop_id, owner, staff } = await seedShop(sql, `d${links}`);
      await fund(owner, "CASH", 100000);
      const personId = await person(staff);
      await sql`update people set deleted_at = now(), deleted_by = ${owner.id} where id = ${personId}`;
      const rows = loanRows({ person_id: personId, direction: "lend", amount: 20000, links });
      const result = await apply(staff, batch([rows]));
      expect(result.rejected).toEqual([]);
      expect(result.accepted.loans).toEqual([rows.loan.id]);
      expect(result.accepted.loan_events).toEqual([rows.event.id]);
      expect(result.accepted.transactions).toEqual([rows.txn.id]);
      expect(result.accepted.legs).toEqual([rows.leg.id]);
      const [loan] = await sql<{ voided: boolean }[]>`select voided_at is not null as voided from loans where id = ${rows.loan.id}`;
      expect(loan?.voided).toBe(true);
      expect((await pockets(sql, shop_id)).CASH).toBe(100000);
      expect(await invariants(sql, shop_id)).toEqual([]);
    });

    it(`${who} 15 and 16: a repayment for a বাতিল loan is stored বাতিল; one larger than the remaining is refused with its money`, async () => {
      const { shop_id, owner } = await seedShop(sql, `r${links}`);
      await fund(owner, "CASH", 100000);
      const personId = await person(owner);
      const open = loanRows({ person_id: personId, direction: "lend", amount: 10000, links });
      expect((await apply(owner, batch([open]))).rejected).toEqual([]);
      const big = repayRows({ loan_id: open.loan.id, direction: "lend", amount: 15000, links });
      const refused = await apply(owner, batch([big]));
      expect(refused.rejected).toEqual(expect.arrayContaining([{ id: big.event.id, reason: "bad_repayment" }, { id: big.txn.id, reason: "bad_repayment" }]));
      expect(refused.accepted.transactions).toEqual([]);
      expect((await pockets(sql, shop_id)).CASH).toBe(90000);
      const ok = repayRows({ loan_id: open.loan.id, direction: "lend", amount: 4000, links });
      expect((await apply(owner, batch([ok]))).rejected).toEqual([]);
      expect((await pockets(sql, shop_id)).CASH).toBe(94000);
      // the owner makes the loan বাতিল on another device (Part B does this through voidLoan)
      await sql`update loans set voided_at = now() where id = ${open.loan.id}`;
      await sql`update loan_events set voided_at = now() where loan_id = ${open.loan.id} and type = 'repayment'`;
      await sql`update transactions set status = 'void', voided_at = now() where loan_id = ${open.loan.id} or loan_event_id in (select id from loan_events where loan_id = ${open.loan.id})`;
      const late = repayRows({ loan_id: open.loan.id, direction: "lend", amount: 3000, links });
      const result = await apply(owner, batch([late]));
      expect(result.rejected).toEqual([]);
      expect(result.accepted.loan_events).toEqual([late.event.id]);
      expect(result.accepted.transactions).toEqual([late.txn.id]);
      expect((await pockets(sql, shop_id)).CASH).toBe(100000);
      expect(await invariants(sql, shop_id)).toEqual([]);
    });

    it(`${who} 17: a LEND over the shop total is refused with its loan; a smaller one in the same batch goes through`, async () => {
      const { shop_id, staff } = await seedShop(sql, `o${links}`);
      await fund(staff, "CASH", 10000);
      const personId = await person(staff);
      const big = loanRows({ person_id: personId, direction: "lend", amount: 50000, links });
      const small = loanRows({ person_id: personId, direction: "lend", amount: 5000, links });
      const result = await apply(staff, batch([big, small]));
      expect(result.rejected).toEqual(expect.arrayContaining([
        { id: big.txn.id, reason: "over_balance" }, { id: big.loan.id, reason: "over_balance" }, { id: big.event.id, reason: "over_balance" },
      ]));
      expect(result.accepted.loans).toEqual([small.loan.id]);
      expect((await pockets(sql, shop_id)).CASH).toBe(5000);
      expect(await invariants(sql, shop_id)).toEqual([]);
    });

    it(`${who}: a loan for a person who doesn't exist is refused with its money`, async () => {
      const { shop_id, staff } = await seedShop(sql, `m${links}`);
      await fund(staff, "CASH", 10000);
      const rows = loanRows({ person_id: crypto.randomUUID(), direction: "borrow", amount: 5000, links });
      const result = await apply(staff, batch([rows]));
      expect(result.rejected).toEqual(expect.arrayContaining([{ id: rows.txn.id, reason: "missing_person" }, { id: rows.loan.id, reason: "missing_person" }]));
      expect((await pockets(sql, shop_id)).CASH).toBe(10000);
      expect(await invariants(sql, shop_id)).toEqual([]);
    });

    it(`${who} 19: sending the same batches again creates nothing new and is all accepted`, async () => {
      const { shop_id, owner } = await seedShop(sql, `s${links}`);
      await fund(owner, "CASH", 50000);
      const personId = await person(owner);
      const open = loanRows({ person_id: personId, direction: "lend", amount: 10000, links });
      const repaid = repayRows({ loan_id: open.loan.id, direction: "lend", amount: 2500, links });
      const body = batch([open, repaid]);
      const first = await apply(owner, body);
      expect(first.rejected).toEqual([]);
      const again = await apply(owner, body);
      expect(again.rejected).toEqual([]);
      expect(again.accepted.transactions.sort()).toEqual([open.txn.id, repaid.txn.id].sort());
      const counted = await sql<{ count: number }[]>`select count(*)::int as count from transactions where shop_id = ${shop_id}`;
      expect(counted[0]?.count).toBe(3);
      expect((await pockets(sql, shop_id)).CASH).toBe(42500);
      expect(await invariants(sql, shop_id)).toEqual([]);
    });
  }
});
