// Real-database test harness for the ledger (owner edit / বাতিল design, I1–I12).
// Builds a throwaway database next to the local one from `.env`. Values are used, never printed.
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import postgres from "postgres";
import type { SessionUser } from "../auth";

function envFile(): Record<string, string> {
  try {
    const out: Record<string, string> = {};
    for (const line of readFileSync(resolve(process.cwd(), ".env"), "utf8").split(/\r?\n/)) {
      const i = line.indexOf("=");
      if (line.trimStart().startsWith("#") || i < 1) continue;
      let value = line.slice(i + 1).trim();
      if (value.length >= 2 && /^(['"]).*\1$/.test(value)) value = value.slice(1, -1);
      out[line.slice(0, i).trim()] = value;
    }
    return out;
  } catch {
    return {};
  }
}

function adminUrl(env: Record<string, string>, database: string) {
  const user = encodeURIComponent(env["POSTGRES_USER"] ?? "");
  const pass = encodeURIComponent(env["POSTGRES_PASSWORD"] ?? "");
  return `postgres://${user}:${pass}@127.0.0.1:${env["POSTGRES_HOST_PORT"] || "3318"}/${database}`;
}

/** Creates `<POSTGRES_DB>_it_<name>` from scratch and points DATABASE_URL at it; null when Postgres is unreachable. */
export async function itDatabase(name: string): Promise<string | null> {
  const env = envFile();
  const base = env["POSTGRES_DB"] ?? "";
  if (!env["POSTGRES_USER"] || !/^[a-z0-9_]+$/i.test(base) || !/^[a-z0-9_]+$/.test(name)) return null;
  const database = `${base}_it_${name}`.toLowerCase();
  const admin = postgres(adminUrl(env, "postgres"), { max: 1, connect_timeout: 3, onnotice: () => {} });
  try {
    await admin.unsafe(`drop database if exists "${database}" with (force)`);
    await admin.unsafe(`create database "${database}"`);
  } catch {
    return null;
  } finally {
    await admin.end({ timeout: 1 }).catch(() => {});
  }
  const url = adminUrl(env, database);
  process.env["DATABASE_URL"] = url;
  process.env["OPENING_PHONE"] = "";
  process.env["OPENING_PIN"] = "";
  return url;
}

export const POCKET_IDS = ["CASH", "BKASH", "NAGAD", "ROCKET", "FLEXI", "PHARMA", "MOBILE"] as const;

type Sql = ReturnType<typeof postgres>;

/** A fresh shop with an owner and a staff member; returns their session users. */
export async function seedShop(sql: Sql, tag: string) {
  const shop_id = crypto.randomUUID();
  const owner: SessionUser = { id: crypto.randomUUID(), shop_id, name: `মালিক ${tag}`, phone: "", role: "admin", shop_name: `দোকান ${tag}`, owner: true };
  const staff: SessionUser = { id: crypto.randomUUID(), shop_id, name: `লিটন ${tag}`, phone: "", role: "employee", shop_name: owner.shop_name, owner: false };
  await sql`insert into shops (id, name) values (${shop_id}, ${owner.shop_name})`;
  for (const user of [owner, staff]) {
    await sql`insert into users (id, shop_id, name, role, pin_hash, pin_salt) values (${user.id}, ${shop_id}, ${user.name}, ${user.role}, 'x', 'x')`;
  }
  await sql`update shops set owner_id = ${owner.id} where id = ${shop_id}`;
  for (const [i, id] of POCKET_IDS.entries()) {
    await sql`insert into pockets (shop_id, id, name_bn, sort) values (${shop_id}, ${id}, ${id}, ${i}) on conflict do nothing`;
  }
  return { shop_id, owner, staff };
}

/** Pocket balances straight from the legs (I1). */
export async function pockets(sql: Sql, shop_id: string) {
  const rows = await sql<{ pocket_id: string; amount: string }[]>`
    select l.pocket_id, coalesce(sum(l.amount_paisa), 0)::text as amount from txn_legs l join transactions t on t.id = l.txn_id
    where l.shop_id = ${shop_id} and t.status = 'active' group by l.pocket_id`;
  const out = Object.fromEntries(POCKET_IDS.map((id) => [id, 0])) as Record<(typeof POCKET_IDS)[number], number>;
  for (const row of rows) out[row.pocket_id as (typeof POCKET_IDS)[number]] = Number(row.amount);
  return out;
}

/** Every broken invariant (I2–I6, I12) for one shop, as readable lines; [] when the ledger is consistent. */
export async function invariants(sql: Sql, shop_id: string): Promise<string[]> {
  const broken: string[] = [];
  const add = (label: string, rows: readonly Record<string, unknown>[]) => { for (const row of rows) broken.push(`${label}: ${JSON.stringify(row)}`); };
  add("I2 loan money", await sql`
    select l.id, l.voided_at is not null as void, count(t.id)::int as entries,
      bool_and(t.status = case when l.voided_at is null then 'active' else 'void' end) as status_ok,
      bool_and(t.amount_paisa = l.principal_paisa) as amount_ok,
      bool_and(t.txn_type = case l.direction when 'lend' then 'LEND' else 'BORROW' end) as type_ok
    from loans l left join transactions t on t.loan_id = l.id
    where l.shop_id = ${shop_id}
    group by l.id
    having count(t.id) <> 1
      or not bool_and(t.status = case when l.voided_at is null then 'active' else 'void' end)
      or not bool_and(t.amount_paisa = l.principal_paisa)
      or not bool_and(t.txn_type = case l.direction when 'lend' then 'LEND' else 'BORROW' end)`);
  add("I2 loan leg", await sql`
    select l.id, count(g.id)::int as legs, coalesce(sum(g.amount_paisa), 0)::bigint as total, bool_and(g.pocket_id = l.pocket_id) as pocket_ok
    from loans l join transactions t on t.loan_id = l.id left join txn_legs g on g.txn_id = t.id
    where l.shop_id = ${shop_id}
    group by l.id, l.direction, l.principal_paisa
    having count(g.id) <> 1 or not bool_and(g.pocket_id = l.pocket_id)
      or coalesce(sum(g.amount_paisa), 0) <> case l.direction when 'lend' then -l.principal_paisa else l.principal_paisa end`);
  add("I2 open event", await sql`
    select l.id from loans l join loan_events e on e.loan_id = l.id and e.type = 'open'
    where l.shop_id = ${shop_id} and e.amount_paisa <> l.principal_paisa`);
  add("I3 repayment money", await sql`
    select e.id, count(t.id)::int as entries
    from loan_events e join loans l on l.id = e.loan_id left join transactions t on t.loan_event_id = e.id
    where e.shop_id = ${shop_id} and e.type = 'repayment'
    group by e.id, e.voided_at, l.voided_at, e.amount_paisa, l.direction
    having count(t.id) <> 1
      or not bool_and(t.status = case when e.voided_at is null and l.voided_at is null then 'active' else 'void' end)
      or not bool_and(t.amount_paisa = e.amount_paisa)
      or not bool_and(t.txn_type = case l.direction when 'lend' then 'REPAY_IN' else 'REPAY_OUT' end)`);
  add("I3 repayment leg", await sql`
    select e.id from loan_events e join loans l on l.id = e.loan_id join transactions t on t.loan_event_id = e.id left join txn_legs g on g.txn_id = t.id
    where e.shop_id = ${shop_id} and e.type = 'repayment'
    group by e.id, e.amount_paisa, l.direction
    having count(g.id) <> 1 or coalesce(sum(g.amount_paisa), 0) <> case l.direction when 'lend' then e.amount_paisa else -e.amount_paisa end`);
  add("I4 loan state", await sql`
    select l.id, l.status, l.principal_paisa, r.paid, l.closed_at is not null as closed_at from loans l
    cross join lateral (select coalesce(sum(e.amount_paisa), 0)::bigint as paid from loan_events e
      where e.loan_id = l.id and e.type = 'repayment' and e.voided_at is null) r
    where l.shop_id = ${shop_id} and l.voided_at is null and (
      r.paid > l.principal_paisa
      or (r.paid = l.principal_paisa) <> (l.status = 'closed')
      or (r.paid = 0) <> (l.status = 'open')
      or (l.status = 'closed') <> (l.closed_at is not null))`);
  add("I5 deleted person", await sql`
    select p.id, count(l.id)::int as loans from people p join loans l on l.person_id = p.id and l.voided_at is null
    where p.shop_id = ${shop_id} and p.deleted_at is not null group by p.id`);
  add("I12 party", await sql`
    select t.id, t.party, p.name from transactions t
    join loans l on l.id = coalesce(t.loan_id, (select e.loan_id from loan_events e where e.id = t.loan_event_id))
    join people p on p.id = l.person_id
    where t.shop_id = ${shop_id} and t.party <> p.name`);
  add("unlinked loan money", await sql`
    select t.id, t.txn_type from transactions t
    where t.shop_id = ${shop_id} and ((t.txn_type in ('LEND', 'BORROW') and t.loan_id is null) or (t.txn_type in ('REPAY_IN', 'REPAY_OUT') and t.loan_event_id is null))`);
  return broken;
}

const dhakaDate = () => new Date(Date.now() + 6 * 3600_000).toISOString().slice(0, 10);

/** Writes one নতুন হিসাব entry through the real sync path; returns its id. */
export async function syncEntry(actor: SessionUser, input: { type: "CASH_IN" | "CASH_OUT" | "FLEXI"; pocket: string; amount: number; phone?: string; party?: string; info?: { name: string; phone: string } }) {
  const { applySync } = await import("../sync-apply");
  const id = crypto.randomUUID();
  const signed = input.type === "CASH_OUT" ? -input.amount : input.amount;
  const phone = input.phone ?? (input.pocket === "PHARMA" || input.pocket === "MOBILE" ? "" : "01711111111");
  const result = await applySync(actor, {
    device_id: "it",
    transactions: [{ id, txn_type: input.type, amount_paisa: input.amount, date: dhakaDate(), status: "active", created_at: Date.now(), phone, party: input.party ?? "" }],
    legs: [{ id: crypto.randomUUID(), txn_id: id, pocket_id: input.pocket, amount_paisa: signed }],
    people: [], loans: [], loan_events: [],
    txn_info: input.info ? [{ txn_id: id, phone: input.info.phone, name: input.info.name, created_at: Date.now() }] : [],
  });
  if (!result.accepted.transactions.includes(id)) throw new Error(`entry refused: ${JSON.stringify(result.rejected)}`);
  return id;
}

/** Puts money into a pocket with an OPENING-free CASH_IN, so spends have a balance. */
export async function fund(actor: SessionUser, pocket: string, amount: number) {
  return syncEntry(actor, { type: "CASH_IN", pocket, amount });
}

export async function audits(sql: Sql, entity_id: string) {
  type Values = { amount_paisa?: number; pocket_id?: string; status?: string; [key: string]: unknown };
  return sql<{ entity: string; action: string; before: Values; after: Values; actor_id: string }[]>`
    select entity, action, before, after, actor_id from ledger_edits where entity_id = ${entity_id} order by at, id`;
}

/** A person, synced as a client writes one. */
export async function syncPerson(actor: SessionUser, name = "করিম", phone = "") {
  const { applySync } = await import("../sync-apply");
  const id = crypto.randomUUID();
  const result = await applySync(actor, { device_id: "it", transactions: [], legs: [], people: [{ id, name, phone, created_at: Date.now() }], loans: [], loan_events: [], txn_info: [] });
  if (!result.accepted.people.includes(id)) throw new Error(`person refused: ${JSON.stringify(result.rejected)}`);
  return id;
}

let clock = Date.now();
const tick = () => (clock = Math.max(clock + 1, Date.now()));

/** A নতুন ধার with links, as a new client writes it: loan, open event, LEND/BORROW entry and its leg. */
export async function syncLoan(actor: SessionUser, input: { person_id: string; direction: "lend" | "borrow"; amount: number; pocket?: string; party?: string }) {
  const { applySync } = await import("../sync-apply");
  const at = tick();
  const loan_id = crypto.randomUUID();
  const txn_id = crypto.randomUUID();
  const pocket = input.pocket ?? "CASH";
  const result = await applySync(actor, {
    device_id: "it",
    people: [],
    loans: [{ id: loan_id, person_id: input.person_id, direction: input.direction, principal_paisa: input.amount, pocket_id: pocket, opened_at: at, due_at: null }],
    loan_events: [{ id: crypto.randomUUID(), loan_id, type: "open", amount_paisa: input.amount, at }],
    transactions: [{ id: txn_id, txn_type: input.direction === "lend" ? "LEND" : "BORROW", amount_paisa: input.amount, date: dhakaDate(), status: "active", created_at: at, phone: "", party: input.party ?? "", loan_id }],
    legs: [{ id: crypto.randomUUID(), txn_id, pocket_id: pocket, amount_paisa: input.direction === "lend" ? -input.amount : input.amount }],
    txn_info: [],
  });
  if (!result.accepted.loans.includes(loan_id)) throw new Error(`loan refused: ${JSON.stringify(result.rejected)}`);
  return { loan_id, txn_id };
}

/** A ফেরত with links (owner only, BR-26). */
export async function syncRepay(actor: SessionUser, input: { loan_id: string; direction: "lend" | "borrow"; amount: number; pocket?: string }) {
  const { applySync } = await import("../sync-apply");
  const at = tick();
  const event_id = crypto.randomUUID();
  const txn_id = crypto.randomUUID();
  const result = await applySync(actor, {
    device_id: "it",
    people: [], loans: [], txn_info: [],
    loan_events: [{ id: event_id, loan_id: input.loan_id, type: "repayment", amount_paisa: input.amount, at }],
    transactions: [{ id: txn_id, txn_type: input.direction === "lend" ? "REPAY_IN" : "REPAY_OUT", amount_paisa: input.amount, date: dhakaDate(), status: "active", created_at: at, phone: "", party: "", loan_event_id: event_id }],
    legs: [{ id: crypto.randomUUID(), txn_id, pocket_id: input.pocket ?? "CASH", amount_paisa: input.direction === "lend" ? input.amount : -input.amount }],
  });
  if (!result.accepted.loan_events.includes(event_id)) throw new Error(`repayment refused: ${JSON.stringify(result.rejected)}`);
  return { event_id, txn_id };
}

/** শুরুর হিসাব as the opening wizard writes it: one OPENING entry with a leg per pocket given. */
export async function syncOpening(actor: SessionUser, amounts: Record<string, number>) {
  const { applySync } = await import("../sync-apply");
  const id = crypto.randomUUID();
  const total = Object.values(amounts).reduce((a, b) => a + b, 0);
  const result = await applySync(actor, {
    device_id: "it",
    transactions: [{ id, txn_type: "OPENING", amount_paisa: total, date: dhakaDate(), status: "active", created_at: tick(), phone: "", party: "" }],
    legs: Object.entries(amounts).map(([pocket_id, amount_paisa]) => ({ id: crypto.randomUUID(), txn_id: id, pocket_id, amount_paisa })),
    people: [], loans: [], loan_events: [], txn_info: [],
  });
  if (!result.accepted.transactions.includes(id)) throw new Error(`opening refused: ${JSON.stringify(result.rejected)}`);
  return id;
}
