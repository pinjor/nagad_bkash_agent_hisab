// @vitest-environment node
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import type { SessionUser } from "../auth";
import { db, type Sql } from "../db";
import { audits, fund, invariants, itDatabase, pockets, seedShop, syncEntry, syncLoan, syncPerson, syncRepay } from "./harness";

const url = await itDatabase("khata");

describe.skipIf(!url)("খাতা: owner edit and বাতিল (ADR-0018, sequences 7–13, 25)", () => {
  let sql: Sql;
  let khata: typeof import("../khata-edits");
  let ledger: typeof import("../ledger");
  beforeAll(async () => {
    sql = await db();
    khata = await import("../khata-edits");
    ledger = await import("../ledger");
  });
  afterAll(async () => { await sql?.end({ timeout: 1 }); });

  const lines = async (actor: SessionUser) => (await ledger.dayHistory(actor, { range: "all", kind: "", pocket: "", voided: true })).days.flatMap((d) => d.lines);
  type LoanView = { id: string; status: string; remaining_paisa: number; principal_paisa: number; pocket_id: string; closed_at: unknown };
  const loanOf = async (actor: SessionUser, id: string) => ((await ledger.loans(actor)) as unknown as LoanView[]).find((l) => l.id === id);
  const lendOpen = async (actor: SessionUser) => (await ledger.balances(actor)).lend_open;
  const edit = (amount: number, pocket = "CASH", due: number | null = null) => ({ principal_paisa: amount, pocket_id: pocket, due_at: due });

  it("7: a loan edit moves the money, today's lend, lend_open and the report line", async () => {
    const { shop_id, owner } = await seedShop(sql, "k7");
    await fund(owner, "BKASH", 100000);
    await fund(owner, "NAGAD", 100000);
    const person = await syncPerson(owner);
    const { loan_id, txn_id } = await syncLoan(owner, { person_id: person, direction: "lend", amount: 50000, pocket: "BKASH" });
    await khata.editLoan(owner, loan_id, edit(60000, "NAGAD"));
    expect(await pockets(sql, shop_id)).toMatchObject({ BKASH: 100000, NAGAD: 40000 });
    expect((await ledger.today(owner)).lend_paisa).toBe(60000);
    expect(await lendOpen(owner)).toBe(60000);
    expect((await lines(owner)).find((l) => l.id === txn_id)).toMatchObject({ amount_paisa: 60000, pocket_id: "NAGAD", edited: true, status: "active" });
    expect(await loanOf(owner, loan_id)).toMatchObject({ principal_paisa: 60000, pocket_id: "NAGAD", remaining_paisa: 60000, status: "open" });
    const trail = await audits(sql, loan_id);
    expect(trail).toHaveLength(1);
    expect(trail[0]).toMatchObject({ entity: "loan", action: "edit", before: { principal_paisa: 50000, pocket_id: "BKASH" }, after: { principal_paisa: 60000, pocket_id: "NAGAD" } });
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("8: not below what was repaid; equal closes it, higher opens it again", async () => {
    const { shop_id, owner } = await seedShop(sql, "k8");
    await fund(owner, "CASH", 100000);
    const person = await syncPerson(owner);
    const { loan_id } = await syncLoan(owner, { person_id: person, direction: "lend", amount: 30000 });
    await syncRepay(owner, { loan_id, direction: "lend", amount: 20000 });
    await expect(khata.editLoan(owner, loan_id, edit(15000))).rejects.toThrow("below_repaid");
    expect(await loanOf(owner, loan_id)).toMatchObject({ principal_paisa: 30000, status: "partial" });
    await khata.editLoan(owner, loan_id, edit(20000));
    const closed = await loanOf(owner, loan_id);
    expect(closed).toMatchObject({ remaining_paisa: 0, status: "closed" });
    expect(closed?.closed_at).not.toBeNull();
    expect(await lendOpen(owner)).toBe(0);
    await khata.editLoan(owner, loan_id, edit(30000));
    const again = await loanOf(owner, loan_id);
    expect(again).toMatchObject({ remaining_paisa: 10000, status: "partial", closed_at: null });
    expect(await lendOpen(owner)).toBe(10000);
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("8b: a bigger lend that takes the total below zero is refused", async () => {
    const { shop_id, owner } = await seedShop(sql, "k8b");
    await fund(owner, "CASH", 10000);
    const person = await syncPerson(owner);
    const { loan_id } = await syncLoan(owner, { person_id: person, direction: "lend", amount: 8000 });
    await expect(khata.editLoan(owner, loan_id, edit(12000))).rejects.toThrow("over_balance");
    expect((await pockets(sql, shop_id)).CASH).toBe(2000);
    await expect(khata.editLoan(owner, loan_id, { principal_paisa: 8000, pocket_id: "PHARMA", due_at: null })).rejects.toThrow("bad_pocket");
    await expect(khata.editLoan(owner, loan_id, edit(0))).rejects.toThrow("bad_amount");
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("9: a loan বাতিল takes its repayments with it and puts the pockets back", async () => {
    const { shop_id, owner } = await seedShop(sql, "k9");
    await fund(owner, "CASH", 100000);
    const before = await pockets(sql, shop_id);
    const person = await syncPerson(owner);
    const { loan_id, txn_id } = await syncLoan(owner, { person_id: person, direction: "lend", amount: 30000 });
    const r1 = await syncRepay(owner, { loan_id, direction: "lend", amount: 5000 });
    const r2 = await syncRepay(owner, { loan_id, direction: "lend", amount: 10000, pocket: "BKASH" });
    expect(await khata.voidLoan(owner, loan_id)).toMatchObject({ repayments: 2 });
    expect(await pockets(sql, shop_id)).toEqual(before);
    expect(await loanOf(owner, loan_id)).toBeUndefined();
    expect(await lendOpen(owner)).toBe(0);
    const all = await lines(owner);
    for (const id of [txn_id, r1.txn_id, r2.txn_id]) expect(all.find((l) => l.id === id)?.status).toBe("void");
    expect((await ledger.today(owner)).lend_paisa).toBe(0);
    await expect(khata.voidLoan(owner, loan_id)).rejects.toThrow("already_void");
    await expect(khata.editLoan(owner, loan_id, edit(1000))).rejects.toThrow("already_void");
    await expect(khata.voidRepayment(owner, r1.event_id)).rejects.toThrow("already_void");
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("10: a repayment বাতিল opens a closed loan again and puts the money back", async () => {
    const { shop_id, owner } = await seedShop(sql, "k10");
    await fund(owner, "CASH", 100000);
    const person = await syncPerson(owner);
    const { loan_id } = await syncLoan(owner, { person_id: person, direction: "lend", amount: 20000 });
    const first = await syncRepay(owner, { loan_id, direction: "lend", amount: 5000 });
    const second = await syncRepay(owner, { loan_id, direction: "lend", amount: 15000 });
    expect(await loanOf(owner, loan_id)).toMatchObject({ status: "closed" });
    await khata.voidRepayment(owner, second.event_id);
    expect(await loanOf(owner, loan_id)).toMatchObject({ status: "partial", remaining_paisa: 15000, closed_at: null });
    expect((await pockets(sql, shop_id)).CASH).toBe(100000 - 20000 + 5000);
    expect((await lines(owner)).find((l) => l.id === second.txn_id)?.status).toBe("void");
    await khata.voidRepayment(owner, first.event_id);
    expect(await loanOf(owner, loan_id)).toMatchObject({ status: "open", remaining_paisa: 20000 });
    await expect(khata.voidRepayment(owner, first.event_id)).rejects.toThrow("already_void");
    expect(await audits(sql, first.event_id)).toMatchObject([{ entity: "loan_event", action: "void" }]);
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("11: a borrow whose money was spent can't be made বাতিল", async () => {
    const { shop_id, owner } = await seedShop(sql, "k11");
    const person = await syncPerson(owner);
    const { loan_id } = await syncLoan(owner, { person_id: person, direction: "borrow", amount: 30000 });
    await syncEntry(owner, { type: "CASH_OUT", pocket: "CASH", amount: 30000 });
    await expect(khata.voidLoan(owner, loan_id)).rejects.toThrow("over_balance");
    expect(await loanOf(owner, loan_id)).toMatchObject({ status: "open" });
    expect((await pockets(sql, shop_id)).CASH).toBe(0);
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("12: deleting a person makes every loan and repayment বাতিল", async () => {
    const { shop_id, owner } = await seedShop(sql, "k12");
    await fund(owner, "CASH", 100000);
    const before = await pockets(sql, shop_id);
    const person = await syncPerson(owner, "রহিম");
    const a = await syncLoan(owner, { person_id: person, direction: "lend", amount: 20000 });
    const b = await syncLoan(owner, { person_id: person, direction: "borrow", amount: 10000, pocket: "BKASH" });
    await syncRepay(owner, { loan_id: a.loan_id, direction: "lend", amount: 5000 });
    await syncRepay(owner, { loan_id: a.loan_id, direction: "lend", amount: 15000 });
    await syncRepay(owner, { loan_id: b.loan_id, direction: "borrow", amount: 4000, pocket: "BKASH" });
    expect(await loanOf(owner, a.loan_id)).toMatchObject({ status: "closed" });
    expect(await khata.deletePerson(owner, person)).toMatchObject({ loans: 2, repayments: 3 });
    expect(await pockets(sql, shop_id)).toEqual(before);
    expect((await ledger.people(owner)).some((p) => p["id"] === person)).toBe(false);
    expect(await ledger.loans(owner)).toEqual([]);
    expect((await ledger.balances(owner))).toMatchObject({ lend_open: 0, borrow_open: 0 });
    await expect(khata.deletePerson(owner, person)).rejects.toThrow("already_void");
    await expect(khata.editPerson(owner, person, { name: "নতুন", phone: "" })).rejects.toThrow("already_void");
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("12b: deleting a person whose money was spent is refused and changes nothing", async () => {
    const { shop_id, owner } = await seedShop(sql, "k12b");
    const person = await syncPerson(owner);
    await syncLoan(owner, { person_id: person, direction: "borrow", amount: 30000 });
    await syncEntry(owner, { type: "CASH_OUT", pocket: "CASH", amount: 25000 });
    await expect(khata.deletePerson(owner, person)).rejects.toThrow("over_balance");
    expect((await ledger.people(owner)).some((p) => p["id"] === person)).toBe(true);
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("13: a rename shows in the report, and a loan synced later gets the new name", async () => {
    const { shop_id, owner, staff } = await seedShop(sql, "k13");
    await fund(owner, "CASH", 100000);
    const person = await syncPerson(owner, "করিম");
    const { loan_id, txn_id } = await syncLoan(owner, { person_id: person, direction: "lend", amount: 20000 });
    const repay = await syncRepay(owner, { loan_id, direction: "lend", amount: 5000 });
    expect(await khata.editPerson(owner, person, { name: "  করিম মিয়া ", phone: "01711111111" })).toMatchObject({ name: "করিম মিয়া", phone: "01711111111" });
    const all = await lines(owner);
    expect(all.find((l) => l.id === txn_id)?.party).toBe("করিম মিয়া");
    expect(all.find((l) => l.id === repay.txn_id)?.party).toBe("করিম মিয়া");
    const later = await syncLoan(staff, { person_id: person, direction: "lend", amount: 1000, party: "করিম" });
    expect((await lines(owner)).find((l) => l.id === later.txn_id)?.party).toBe("করিম মিয়া");
    await expect(khata.editPerson(owner, person, { name: " ", phone: "" })).rejects.toThrow("bad_name");
    await expect(khata.editPerson(owner, person, { name: "করিম", phone: "0171" })).rejects.toThrow("bad_phone");
    expect(await audits(sql, person)).toMatchObject([{ entity: "person", action: "edit", before: { name: "করিম", phone: "" }, after: { name: "করিম মিয়া", phone: "01711111111" } }]);
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("25: an old loan with no money entry: amount, pocket and বাতিল are refused, the due date can change", async () => {
    const { owner } = await seedShop(sql, "k25");
    await fund(owner, "CASH", 100000);
    const person = await syncPerson(owner);
    const loan_id = crypto.randomUUID();
    await sql`insert into loans (id, shop_id, person_id, direction, principal_paisa, pocket_id, opened_at, status, created_by) values (${loan_id}, ${owner.shop_id}, ${person}, 'lend', 5000, 'CASH', now(), 'open', ${owner.id})`;
    await sql`insert into loan_events (id, shop_id, loan_id, type, amount_paisa, at, actor_id) values (${crypto.randomUUID()}, ${owner.shop_id}, ${loan_id}, 'open', 5000, now(), ${owner.id})`;
    await expect(khata.editLoan(owner, loan_id, edit(6000))).rejects.toThrow("unlinked");
    await expect(khata.editLoan(owner, loan_id, edit(5000, "BKASH"))).rejects.toThrow("unlinked");
    await expect(khata.voidLoan(owner, loan_id)).rejects.toThrow("unlinked");
    await expect(khata.deletePerson(owner, person)).rejects.toThrow("unlinked");
    const due = Date.parse("2027-01-05T12:00:00Z");
    await khata.editLoan(owner, loan_id, edit(5000, "CASH", due));
    const [row] = await sql<{ due_at: Date }[]>`select due_at from loans where id = ${loan_id}`;
    expect(row?.due_at.getTime()).toBe(due);
  });

  it("6: staff are refused on every খাতা route and nothing changes", async () => {
    const { shop_id, owner, staff } = await seedShop(sql, "k6");
    await fund(owner, "CASH", 100000);
    const person = await syncPerson(owner);
    const { loan_id } = await syncLoan(owner, { person_id: person, direction: "lend", amount: 20000 });
    const { event_id } = await syncRepay(owner, { loan_id, direction: "lend", amount: 5000 });
    await expect(khata.editPerson(staff, person, { name: "x", phone: "" })).rejects.toThrow("forbidden");
    await expect(khata.deletePerson(staff, person)).rejects.toThrow("forbidden");
    await expect(khata.editLoan(staff, loan_id, edit(1000))).rejects.toThrow("forbidden");
    await expect(khata.voidLoan(staff, loan_id)).rejects.toThrow("forbidden");
    await expect(khata.voidRepayment(staff, event_id)).rejects.toThrow("forbidden");
    expect(await loanOf(owner, loan_id)).toMatchObject({ principal_paisa: 20000, remaining_paisa: 15000 });
    expect(await invariants(sql, shop_id)).toEqual([]);
  });

  it("another shop's records are not found", async () => {
    const one = await seedShop(sql, "k-a");
    const two = await seedShop(sql, "k-b");
    await fund(one.owner, "CASH", 100000);
    const person = await syncPerson(one.owner);
    const { loan_id } = await syncLoan(one.owner, { person_id: person, direction: "lend", amount: 1000 });
    await expect(khata.voidLoan(two.owner, loan_id)).rejects.toThrow("bad_loan");
    await expect(khata.deletePerson(two.owner, person)).rejects.toThrow("bad_person");
  });
});
