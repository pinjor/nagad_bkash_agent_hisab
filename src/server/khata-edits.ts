// খাতা owner edit and বাতিল (ADR-0018): people, loans and repayments. Same rules as entries
// (ADR-0017): owner only, the shop row locked, the total checked (I8), one audit row per change.
import type { SessionUser } from "./auth";
import { db } from "./db";
import { admin, audit, guardTotal, idOf, lockShop, VOID_REASON, type Tx } from "./edits";
import { POCKETS, validPhone } from "./policy";

type LoanRow = { id: string; person_id: string; direction: "lend" | "borrow"; principal_paisa: string; pocket_id: string; due_at: Date | null; status: string; closed_at: Date | null; voided_at: Date | null };
type Money = { id: string; leg_id: string | null; leg_amount: string };
type Repayment = { id: string; amount_paisa: string; txn: string | null; leg_amount: string };

/** The money entry linked to a loan (loan_id) or a repayment (loan_event_id), with its one leg. */
async function moneyOf(tx: Tx, shopId: string, link: { loan_id?: string; loan_event_id?: string }) {
  const rows = link.loan_id
    ? await tx<Money[]>`select t.id, min(l.id::text) as leg_id, coalesce(sum(l.amount_paisa), 0)::text as leg_amount from transactions t left join txn_legs l on l.txn_id = t.id where t.shop_id = ${shopId} and t.loan_id = ${link.loan_id} group by t.id`
    : await tx<Money[]>`select t.id, min(l.id::text) as leg_id, coalesce(sum(l.amount_paisa), 0)::text as leg_amount from transactions t left join txn_legs l on l.txn_id = t.id where t.shop_id = ${shopId} and t.loan_event_id = ${link.loan_event_id ?? ""} group by t.id`;
  return rows[0] ?? null;
}

async function lockedLoan(tx: Tx, actor: SessionUser, id: string) {
  const rows = await tx<LoanRow[]>`select id, person_id, direction, principal_paisa::text, pocket_id, due_at, status, closed_at, voided_at from loans where id = ${id} and shop_id = ${actor.shop_id} for update`;
  const loan = rows[0];
  if (!loan) throw new Error("bad_loan");
  if (loan.voided_at) throw new Error("already_void");
  return loan;
}

/** Active repayments of a loan with their linked money entries (txn null when unlinked). */
async function repaymentsOf(tx: Tx, shopId: string, loanId: string) {
  return tx<Repayment[]>`
    select e.id, e.amount_paisa::text, t.id as txn, coalesce((select sum(g.amount_paisa) from txn_legs g where g.txn_id = t.id), 0)::text as leg_amount
    from loan_events e left join transactions t on t.loan_event_id = e.id and t.shop_id = e.shop_id
    where e.shop_id = ${shopId} and e.loan_id = ${loanId} and e.type = 'repayment' and e.voided_at is null
    order by e.at, e.id`;
}

/** I4: status and closed_at from the principal and what is still repaid. */
async function restate(tx: Tx, loanId: string, principal: number, paid: number, closedAt: Date | null) {
  const left = principal - paid;
  const status = left === 0 ? "closed" : paid === 0 ? "open" : "partial";
  const closed = left === 0 ? closedAt ?? new Date() : null;
  await tx`update loans set status = ${status}, closed_at = ${closed} where id = ${loanId}`;
  return { status, remaining_paisa: left };
}

async function voidMoney(tx: Tx, actor: SessionUser, ids: string[]) {
  if (ids.length) await tx`update transactions set status = 'void', void_reason = ${VOID_REASON}, voided_at = now(), voided_by = ${actor.id} where shop_id = ${actor.shop_id} and id in ${tx(ids)} and status = 'active'`;
}

/** Everything a loan বাতিল touches, refused as `unlinked` if any part has no money entry. */
async function loanParts(tx: Tx, actor: SessionUser, loan: LoanRow) {
  const money = await moneyOf(tx, actor.shop_id, { loan_id: loan.id });
  const repayments = await repaymentsOf(tx, actor.shop_id, loan.id);
  if (!money || repayments.some((r) => !r.txn)) throw new Error("unlinked");
  const moved = Number(money.leg_amount) + repayments.reduce((sum, r) => sum + Number(r.leg_amount), 0);
  return { money, repayments, moved };
}

async function voidLoanParts(tx: Tx, actor: SessionUser, loan: LoanRow, parts: Awaited<ReturnType<typeof loanParts>>, reason = VOID_REASON) {
  await voidMoney(tx, actor, [parts.money.id, ...parts.repayments.map((r) => r.txn!)]);
  if (parts.repayments.length) await tx`update loan_events set voided_at = now(), voided_by = ${actor.id} where id in ${tx(parts.repayments.map((r) => r.id))}`;
  await tx`update loans set voided_at = now(), voided_by = ${actor.id}, void_reason = ${reason} where id = ${loan.id}`;
  await audit(tx, actor, "loan", loan.id, "void", { status: loan.status }, { status: "void", repayments: parts.repayments.length });
}

function checkName(value: unknown) {
  const name = String(value ?? "").trim().slice(0, 80);
  if (!name) throw new Error("bad_name");
  return name;
}

function checkPhone(value: unknown) {
  const raw = String(value ?? "").trim();
  if (!raw) return "";
  const phone = validPhone(raw);
  if (!phone) throw new Error("bad_phone");
  return phone;
}

/** মানুষ এডিট: name and phone; every money entry of their loans and repayments takes the new name (I12). */
export async function editPerson(actor: SessionUser, rawId: string, input: { name?: unknown; phone?: unknown }) {
  admin(actor);
  const id = idOf(rawId, "bad_person");
  const name = checkName(input.name);
  const phone = checkPhone(input.phone);
  const sql = await db();
  return sql.begin(async (tx) => {
    await lockShop(tx, actor.shop_id);
    const rows = await tx<{ name: string; phone: string; deleted_at: Date | null }[]>`select name, phone, deleted_at from people where id = ${id} and shop_id = ${actor.shop_id} for update`;
    const person = rows[0];
    if (!person) throw new Error("bad_person");
    if (person.deleted_at) throw new Error("already_void");
    await tx`update people set name = ${name}, phone = ${phone}, edited_at = now(), edited_by = ${actor.id} where id = ${id}`;
    await tx`
      update transactions t set party = ${name}
      where t.shop_id = ${actor.shop_id} and (
        t.loan_id in (select l.id from loans l where l.person_id = ${id})
        or t.loan_event_id in (select e.id from loan_events e join loans l on l.id = e.loan_id where l.person_id = ${id}))`;
    await audit(tx, actor, "person", id, "edit", { name: person.name, phone: person.phone }, { name, phone });
    return { id, name, phone };
  });
}

/** মানুষ মুছুন: every active loan becomes বাতিল as in voidLoan, then the person is marked deleted (I5). */
export async function deletePerson(actor: SessionUser, rawId: string) {
  admin(actor);
  const id = idOf(rawId, "bad_person");
  const sql = await db();
  return sql.begin(async (tx) => {
    await lockShop(tx, actor.shop_id);
    const rows = await tx<{ deleted_at: Date | null }[]>`select deleted_at from people where id = ${id} and shop_id = ${actor.shop_id} for update`;
    if (!rows[0]) throw new Error("bad_person");
    if (rows[0].deleted_at) throw new Error("already_void");
    const loans = await tx<LoanRow[]>`select id, person_id, direction, principal_paisa::text, pocket_id, due_at, status, closed_at, voided_at from loans where person_id = ${id} and shop_id = ${actor.shop_id} and voided_at is null order by opened_at for update`;
    const parts = [];
    for (const loan of loans) parts.push(await loanParts(tx, actor, loan));
    await guardTotal(tx, actor.shop_id, -parts.reduce((sum, p) => sum + p.moved, 0));
    for (const [index, loan] of loans.entries()) await voidLoanParts(tx, actor, loan, parts[index]!, "মানুষ মুছে ফেলা হয়েছে");
    await tx`update people set deleted_at = now(), deleted_by = ${actor.id} where id = ${id}`;
    const repayments = parts.reduce((sum, p) => sum + p.repayments.length, 0);
    await audit(tx, actor, "person", id, "void", { deleted: false }, { deleted: true, loans: loans.length, repayments });
    return { id, loans: loans.length, repayments };
  });
}

/** ধার এডিট: principal (> 0, ≥ repaid), pocket and due date. Amount and pocket need the linked money entry. */
export async function editLoan(actor: SessionUser, rawId: string, input: { principal_paisa?: unknown; pocket_id?: unknown; due_at?: unknown }) {
  admin(actor);
  const id = idOf(rawId, "bad_loan");
  const principal = Number(input.principal_paisa);
  if (!Number.isInteger(principal) || principal <= 0 || principal > 100_000_000_000) throw new Error("bad_amount");
  const pocket = String(input.pocket_id ?? "");
  if (!(POCKETS as readonly string[]).includes(pocket) || pocket === "PHARMA" || pocket === "MOBILE") throw new Error("bad_pocket");
  const due = input.due_at == null || input.due_at === "" ? null : new Date(Number(input.due_at));
  if (due && Number.isNaN(due.getTime())) throw new Error("bad_due");
  const sql = await db();
  return sql.begin(async (tx) => {
    await lockShop(tx, actor.shop_id);
    const loan = await lockedLoan(tx, actor, id);
    if (loan.direction === "borrow" && pocket === "FLEXI") throw new Error("bad_pocket");
    const old = Number(loan.principal_paisa);
    const money = await moneyOf(tx, actor.shop_id, { loan_id: id });
    if (!money && (principal !== old || pocket !== loan.pocket_id)) throw new Error("unlinked");
    const repayments = await repaymentsOf(tx, actor.shop_id, id);
    const paid = repayments.reduce((sum, r) => sum + Number(r.amount_paisa), 0);
    if (principal < paid) throw new Error("below_repaid");
    const signed = loan.direction === "lend" ? -principal : principal;
    if (money) {
      await guardTotal(tx, actor.shop_id, signed - Number(money.leg_amount));
      await tx`update transactions set amount_paisa = ${principal}, edited_at = now(), edited_by = ${actor.id} where id = ${money.id}`;
      await tx`update txn_legs set pocket_id = ${pocket}, amount_paisa = ${signed} where txn_id = ${money.id}`;
    }
    await tx`update loans set principal_paisa = ${principal}, pocket_id = ${pocket}, due_at = ${due}, edited_at = now(), edited_by = ${actor.id} where id = ${id}`;
    await tx`update loan_events set amount_paisa = ${principal} where loan_id = ${id} and type = 'open'`;
    const state = await restate(tx, id, principal, paid, loan.closed_at);
    const before = { principal_paisa: old, pocket_id: loan.pocket_id, due_at: loan.due_at ? loan.due_at.toISOString() : null };
    const after = { principal_paisa: principal, pocket_id: pocket, due_at: due ? due.toISOString() : null };
    await audit(tx, actor, "loan", id, "edit", before, after);
    return { id, ...after, ...state };
  });
}

/** ধার মুছুন: the loan, its money entry, its repayments and theirs become বাতিল. */
export async function voidLoan(actor: SessionUser, rawId: string) {
  admin(actor);
  const id = idOf(rawId, "bad_loan");
  const sql = await db();
  return sql.begin(async (tx) => {
    await lockShop(tx, actor.shop_id);
    const loan = await lockedLoan(tx, actor, id);
    const parts = await loanParts(tx, actor, loan);
    await guardTotal(tx, actor.shop_id, -parts.moved);
    await voidLoanParts(tx, actor, loan, parts);
    return { id, repayments: parts.repayments.length };
  });
}

/** ফেরত মুছুন: the repayment and its money entry become বাতিল; বাকি goes back up (I4). */
export async function voidRepayment(actor: SessionUser, rawId: string) {
  admin(actor);
  const id = idOf(rawId, "bad_repayment");
  const sql = await db();
  return sql.begin(async (tx) => {
    await lockShop(tx, actor.shop_id);
    const rows = await tx<{ loan_id: string; amount_paisa: string; voided_at: Date | null }[]>`select loan_id, amount_paisa::text, voided_at from loan_events where id = ${id} and shop_id = ${actor.shop_id} and type = 'repayment' for update`;
    const event = rows[0];
    if (!event) throw new Error("bad_repayment");
    const loan = await lockedLoan(tx, actor, event.loan_id);
    if (event.voided_at) throw new Error("already_void");
    const money = await moneyOf(tx, actor.shop_id, { loan_event_id: id });
    if (!money) throw new Error("unlinked");
    await guardTotal(tx, actor.shop_id, -Number(money.leg_amount));
    await voidMoney(tx, actor, [money.id]);
    await tx`update loan_events set voided_at = now(), voided_by = ${actor.id} where id = ${id}`;
    const left = await repaymentsOf(tx, actor.shop_id, loan.id);
    const state = await restate(tx, loan.id, Number(loan.principal_paisa), left.reduce((sum, r) => sum + Number(r.amount_paisa), 0), loan.closed_at);
    await audit(tx, actor, "loan_event", id, "void", { status: "active", amount_paisa: Number(event.amount_paisa) }, { status: "void" });
    return { id, loan_id: loan.id, ...state };
  });
}
