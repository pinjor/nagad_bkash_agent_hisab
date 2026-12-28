// POST /api/sync, bundle-aware (ADR-0017, sync-protocol §5). A loan or repayment and its money entry are accepted or
// refused together (I10). Rows that arrive after their person was deleted or their loan made বাতিল are stored বাতিল
// and reported accepted, so phones purge them (I11). Money entries of loans carry the person's current name (I12).
import type { SessionUser } from "./auth";
import { db } from "./db";
import { lockShop, type Tx } from "./edits";
import { repay } from "./ledger";
import { dropStale, reviewSync, type SyncBody, type SyncEvent, type SyncLeg, type SyncLoan, type SyncTxn } from "./policy";

const PERSON_GONE = "মানুষ মুছে ফেলা হয়েছে";
const LOAN_GONE = "ধার বাতিল হয়েছে";
type Ids = { transactions: string[]; legs: string[]; people: string[]; loans: string[]; loan_events: string[]; txn_info: string[] };
const isLoanMoney = (t: SyncTxn) => t.txn_type === "LEND" || t.txn_type === "BORROW";
const isRepayMoney = (t: SyncTxn) => t.txn_type === "REPAY_IN" || t.txn_type === "REPAY_OUT";

export async function applySync(actor: SessionUser, body: SyncBody) {
  const sql = await db();
  const accepted: Ids = { transactions: [], legs: [], people: [], loans: [], loan_events: [], txn_info: [] };
  const rejected: { id: string; reason: string }[] = [];
  const shop = actor.shop_id;
  await sql.begin(async (tx) => {
    await lockShop(tx, shop);
    // The test reset (ADR-0024): a phone that saw an older epoch is refused whole; a build that sends none loses only
    // the rows written before the reset. Read under the lock, so a reset can't land between the check and the inserts.
    const state = (await tx<{ data_epoch: number; data_reset_at: Date | null }[]>`select data_epoch, data_reset_at from shops where id = ${shop}`)[0];
    const sent = typeof body.data_epoch === "number" ? body.data_epoch : null;
    if (sent != null && sent !== Number(state?.data_epoch ?? 0)) throw new Error("data_reset");
    const fresh = sent == null && state?.data_reset_at ? dropStale(body, new Date(state.data_reset_at).getTime()) : { body, rejected: [] };
    const reviewed = reviewSync(actor.role, fresh.body);
    const { transactions, legs, people, loans, loan_events } = reviewed.accept;
    rejected.push(...fresh.rejected, ...reviewed.rejected);
    for (const person of people) {
      await tx`insert into people (id, shop_id, name, phone, created_at, created_by) values (${person.id}, ${shop}, ${person.name.trim().slice(0, 80)}, ${String(person.phone ?? "").slice(0, 20)}, ${new Date(person.created_at)}, ${actor.id}) on conflict (id) do nothing`;
      accepted.people.push(person.id);
    }

    // Pair money entries with their loan or repayment: by the link new clients send, else by the exact clock reading.
    const legsOf = new Map<string, SyncLeg[]>();
    for (const leg of legs) legsOf.set(leg.txn_id, [...(legsOf.get(leg.txn_id) ?? []), leg]);
    const openOf = new Map<string, SyncEvent[]>();
    for (const event of loan_events) if (event.type === "open") openOf.set(event.loan_id, [...(openOf.get(event.loan_id) ?? []), event]);
    const repayments = loan_events.filter((event) => event.type === "repayment");
    const loanOf = new Map<string, SyncLoan>();
    const eventOf = new Map<string, SyncEvent>();
    const pairedLoans = new Set<string>();
    const pairedEvents = new Set<string>();
    for (const txn of transactions) {
      if (isLoanMoney(txn)) {
        const lend = txn.txn_type === "LEND";
        const loan = txn.loan_id
          ? loans.find((row) => row.id === txn.loan_id)
          : loans.find((row) => !pairedLoans.has(row.id) && row.opened_at === txn.created_at && row.principal_paisa === txn.amount_paisa && (row.direction === "lend") === lend);
        if (loan && !pairedLoans.has(loan.id)) { loanOf.set(txn.id, loan); pairedLoans.add(loan.id); }
      } else if (isRepayMoney(txn)) {
        const event = txn.loan_event_id
          ? repayments.find((row) => row.id === txn.loan_event_id)
          : repayments.find((row) => !pairedEvents.has(row.id) && row.at === txn.created_at && row.amount_paisa === txn.amount_paisa);
        if (event && !pairedEvents.has(event.id)) { eventOf.set(txn.id, event); pairedEvents.add(event.id); }
      }
    }

    let pool: number | null = null;
    const cashPool = async () => {
      if (pool != null) return pool;
      const rows = await tx<{ amount: string }[]>`select coalesce(sum(l.amount_paisa), 0)::bigint as amount from txn_legs l join transactions t on t.id = l.txn_id where l.shop_id = ${shop} and t.status = 'active'`;
      pool = Number(rows[0]?.amount ?? 0);
      return pool;
    };
    const move = (amount: number) => { if (pool != null) pool += amount; };
    const exists = async (table: "transactions" | "loans" | "loan_events", id: string) =>
      (table === "transactions" ? await tx`select 1 from transactions where id = ${id} and shop_id = ${shop}`
        : table === "loans" ? await tx`select 1 from loans where id = ${id} and shop_id = ${shop}`
        : await tx`select 1 from loan_events where id = ${id} and shop_id = ${shop}`).length > 0;
    const acceptAll = (ids: Partial<Ids>) => { for (const [key, list] of Object.entries(ids)) accepted[key as keyof Ids].push(...(list ?? [])); };
    const refuseAll = (ids: Partial<Ids>, reason: string) => { for (const key of ["transactions", "loans", "loan_events"] as const) for (const id of ids[key] ?? []) rejected.push({ id, reason }); };
    const insertLegs = async (rows: SyncLeg[]) => {
      for (const leg of rows) await tx`insert into txn_legs (id, shop_id, txn_id, pocket_id, amount_paisa) values (${leg.id}, ${shop}, ${leg.txn_id}, ${leg.pocket_id}, ${leg.amount_paisa}) on conflict (id) do nothing`;
    };
    const insertTxn = async (txn: SyncTxn, extra: { status: "active" | "void"; reason?: string; party: string; loanId?: string | null; eventId?: string | null }) => {
      await tx`insert into transactions (id, shop_id, txn_type, amount_paisa, date, status, device_id, created_by, created_at, phone, party, loan_id, loan_event_id, void_reason, voided_at)
        values (${txn.id}, ${shop}, ${txn.txn_type}, ${txn.amount_paisa}, ${txn.date}, ${extra.status}, ${reviewed.accept.device_id}, ${actor.id}, ${new Date(txn.created_at)}, ${txn.phone ?? ""}, ${extra.party},
          ${extra.loanId ?? null}, ${extra.eventId ?? null}, ${extra.status === "void" ? extra.reason ?? null : null}, ${extra.status === "void" ? new Date() : null})
        on conflict (id) do nothing`;
    };

    async function loanBundle(txn: SyncTxn, loan: SyncLoan) {
      const open = openOf.get(loan.id) ?? [];
      const own = legsOf.get(txn.id) ?? [];
      const ids = { loans: [loan.id], loan_events: open.map((e) => e.id), transactions: [txn.id], legs: own.map((l) => l.id) };
      if (await exists("loans", loan.id)) { acceptAll(ids); return; }
      const signed = loan.direction === "lend" ? -loan.principal_paisa : loan.principal_paisa;
      if (txn.amount_paisa !== loan.principal_paisa || own.length !== 1 || own[0]?.pocket_id !== loan.pocket_id || own[0]?.amount_paisa !== signed) { refuseAll(ids, "bad_loan"); return; }
      const [person] = await tx<{ name: string; gone: boolean }[]>`select name, deleted_at is not null as gone from people where id = ${loan.person_id} and shop_id = ${shop}`;
      if (!person) { refuseAll(ids, "missing_person"); return; }
      if (!person.gone && loan.direction === "lend" && loan.principal_paisa > await cashPool()) { refuseAll(ids, "over_balance"); return; }
      await tx`insert into loans (id, shop_id, person_id, direction, principal_paisa, pocket_id, opened_at, due_at, status, created_by, voided_at, void_reason)
        values (${loan.id}, ${shop}, ${loan.person_id}, ${loan.direction}, ${loan.principal_paisa}, ${loan.pocket_id}, ${new Date(loan.opened_at)}, ${loan.due_at ? new Date(loan.due_at) : null}, 'open', ${actor.id},
          ${person.gone ? new Date() : null}, ${person.gone ? PERSON_GONE : null})`;
      for (const event of open) {
        await tx`insert into loan_events (id, shop_id, loan_id, type, amount_paisa, at, actor_id, note) values (${event.id}, ${shop}, ${loan.id}, 'open', ${loan.principal_paisa}, ${new Date(event.at)}, ${actor.id}, ${String(event.note ?? "").slice(0, 200)}) on conflict (id) do nothing`;
      }
      await insertTxn(txn, { status: person.gone ? "void" : "active", reason: PERSON_GONE, party: person.name, loanId: loan.id });
      await insertLegs(own);
      if (!person.gone) move(signed);
      acceptAll(ids);
    }

    async function repayBundle(txn: SyncTxn, event: SyncEvent) {
      const own = legsOf.get(txn.id) ?? [];
      const ids = { loan_events: [event.id], transactions: [txn.id], legs: own.map((l) => l.id) };
      if (await exists("loan_events", event.id)) { acceptAll(ids); return; }
      const [loan] = await tx<{ direction: string; voided: boolean; name: string }[]>`
        select l.direction, l.voided_at is not null as voided, coalesce(p.name, '') as name from loans l left join people p on p.id = l.person_id
        where l.id = ${event.loan_id} and l.shop_id = ${shop}`;
      const signed = loan?.direction === "lend" ? event.amount_paisa : -event.amount_paisa;
      const typeOk = loan && (loan.direction === "lend") === (txn.txn_type === "REPAY_IN");
      if (!loan || !typeOk || txn.amount_paisa !== event.amount_paisa || own.length !== 1 || own[0]?.amount_paisa !== signed) { refuseAll(ids, "bad_repayment"); return; }
      if (loan.voided) {
        await tx`insert into loan_events (id, shop_id, loan_id, type, amount_paisa, at, actor_id, note, voided_at) values (${event.id}, ${shop}, ${event.loan_id}, 'repayment', ${event.amount_paisa}, ${new Date(event.at)}, ${actor.id}, ${String(event.note ?? "")}, now())`;
        await insertTxn(txn, { status: "void", reason: LOAN_GONE, party: loan.name, eventId: event.id });
        await insertLegs(own);
        acceptAll(ids);
        return;
      }
      const ok = await repay(tx, actor, { loan_id: event.loan_id, amount_paisa: event.amount_paisa, at: event.at, event_id: event.id, note: event.note ?? "", withTxn: false });
      if (!ok) { refuseAll(ids, "bad_repayment"); return; }
      await insertTxn(txn, { status: "active", party: loan.name, eventId: event.id });
      await insertLegs(own);
      acceptAll(ids);
    }

    async function plain(txn: SyncTxn) {
      const own = legsOf.get(txn.id) ?? [];
      const ids = { transactions: [txn.id], legs: own.map((l) => l.id) };
      if (await exists("transactions", txn.id)) { await insertLegs(own); acceptAll(ids); return; }
      if (isLoanMoney(txn) || isRepayMoney(txn)) { refuseAll(ids, txn.loan_id || txn.loan_event_id ? "missing_loan" : "bad_txn"); return; }
      const spends = txn.txn_type === "CASH_OUT";
      if (spends && txn.amount_paisa > await cashPool()) { refuseAll(ids, "over_balance"); return; }
      await insertTxn(txn, { status: "active", party: txn.party ?? "" });
      await insertLegs(own);
      // As before: only CASH_IN and CASH_OUT move the in-batch total here; OPENING and FLEXI don't (sync-protocol §5, a quirk).
      if (txn.txn_type === "CASH_IN") move(txn.amount_paisa);
      if (spends) move(-txn.amount_paisa);
      acceptAll(ids);
    }

    for (const txn of transactions) {
      const loan = loanOf.get(txn.id);
      const event = eventOf.get(txn.id);
      if (loan) await loanBundle(txn, loan);
      else if (event) await repayBundle(txn, event);
      else await plain(txn);
    }

    // Rows sent without their money entry (older batches): today's handling, plus linking the entry the server already has.
    for (const loan of loans.filter((row) => !pairedLoans.has(row.id))) {
      const open = openOf.get(loan.id) ?? [];
      const ids = { loans: [loan.id], loan_events: open.map((e) => e.id) };
      if (await exists("loans", loan.id)) { acceptAll(ids); continue; }
      const [person] = await tx<{ gone: boolean }[]>`select deleted_at is not null as gone from people where id = ${loan.person_id} and shop_id = ${shop}`;
      if (!person) { refuseAll(ids, "missing_person"); continue; }
      await tx`insert into loans (id, shop_id, person_id, direction, principal_paisa, pocket_id, opened_at, due_at, status, created_by, voided_at, void_reason)
        values (${loan.id}, ${shop}, ${loan.person_id}, ${loan.direction}, ${loan.principal_paisa}, ${loan.pocket_id}, ${new Date(loan.opened_at)}, ${loan.due_at ? new Date(loan.due_at) : null}, 'open', ${actor.id},
          ${person.gone ? new Date() : null}, ${person.gone ? PERSON_GONE : null})`;
      for (const event of open) await tx`insert into loan_events (id, shop_id, loan_id, type, amount_paisa, at, actor_id, note) values (${event.id}, ${shop}, ${loan.id}, 'open', ${loan.principal_paisa}, ${new Date(event.at)}, ${actor.id}, '') on conflict (id) do nothing`;
      const type = loan.direction === "lend" ? "LEND" : "BORROW";
      await tx`update transactions set loan_id = ${loan.id}, status = case when ${person.gone} then 'void' else status end
        where id = (select id from transactions where shop_id = ${shop} and loan_id is null and txn_type = ${type} and amount_paisa = ${loan.principal_paisa} and created_at = ${new Date(loan.opened_at)} limit 1)`;
      acceptAll(ids);
    }
    for (const event of repayments.filter((row) => !pairedEvents.has(row.id))) {
      if (await exists("loan_events", event.id)) { acceptAll({ loan_events: [event.id] }); continue; }
      const ok = await repay(tx, actor, { loan_id: event.loan_id, amount_paisa: event.amount_paisa, at: event.at, event_id: event.id, note: event.note ?? "", withTxn: false });
      if (!ok) { rejected.push({ id: event.id, reason: "bad_repayment" }); continue; }
      await tx`update transactions set loan_event_id = ${event.id}
        where id = (select id from transactions where shop_id = ${shop} and loan_event_id is null and txn_type in ('REPAY_IN', 'REPAY_OUT') and amount_paisa = ${event.amount_paisa} and created_at = ${new Date(event.at)} limit 1)`;
      accepted.loan_events.push(event.id);
    }
    const sentTxns = new Set(transactions.map((t) => t.id));
    for (const leg of legs.filter((row) => !sentTxns.has(row.txn_id))) {
      const rows = await tx`insert into txn_legs (id, shop_id, txn_id, pocket_id, amount_paisa) select ${leg.id}, ${shop}, ${leg.txn_id}, ${leg.pocket_id}, ${leg.amount_paisa} where exists (select 1 from transactions t where t.id = ${leg.txn_id} and t.shop_id = ${shop}) on conflict (id) do nothing returning id`;
      const known = rows.length || (await tx`select id from txn_legs where id = ${leg.id} and shop_id = ${shop}`).length;
      if (known) accepted.legs.push(leg.id);
      else rejected.push({ id: leg.id, reason: "missing_txn" });
    }

    for (const info of reviewed.accept.txn_info) {
      // Only rides on an entry of this shop that is on the server (it may have been refused as over_balance above).
      await tx`insert into txn_info (txn_id, shop_id, phone, name, address, remarks, created_at, created_by) select ${info.txn_id}, ${shop}, ${info.phone}, ${info.name}, ${info.address ?? ""}, ${info.remarks ?? ""}, ${new Date(info.created_at || Date.now())}, ${actor.id} where exists (select 1 from transactions t where t.id = ${info.txn_id} and t.shop_id = ${shop}) on conflict (txn_id) do nothing`;
      const known = (await tx`select txn_id from txn_info where txn_id = ${info.txn_id} and shop_id = ${shop}`).length;
      if (known) accepted.txn_info.push(info.txn_id);
      else rejected.push({ id: info.txn_id, reason: "bad_info" });
    }
    // A void sent by a client is only the opening undo (web); anything else would bypass the owner checks (ADR-0017).
    for (const txn of reviewed.voids) {
      const done = await tx`update transactions set status = 'void', void_reason = ${txn.void_reason ?? "void"}, voided_at = now(), voided_by = ${actor.id} where id = ${txn.id} and shop_id = ${shop} and txn_type = 'OPENING' returning id`;
      const known = done.length || (await tx`select 1 from transactions where id = ${txn.id} and shop_id = ${shop} and txn_type = 'OPENING'`).length;
      if (known) accepted.transactions.push(txn.id);
      else rejected.push({ id: txn.id, reason: "not_editable" });
    }
  });
  return { accepted, rejected };
}
