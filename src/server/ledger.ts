import { checkPin, createSession, hashPin, type SessionUser } from "./auth";
import { db } from "./db";
import { lockShop, type Tx } from "./edits";
import { POCKETS } from "./policy";
import { resetAllowed } from "./reset";
import { roleOf, staffTarget } from "./staff";
import { isLang } from "../i18n/text";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const pocketSeed = [
  ["CASH", "হাতে নগদ", 0],
  ["BKASH", "বিকাশ", 1],
  ["NAGAD", "নগদ", 2],
  ["ROCKET", "রকেট", 3],
  ["FLEXI", "ফ্লেক্সিলোড", 4],
  ["PHARMA", "ফার্মেসি", 5],
  ["MOBILE", "মোবাইল", 6],
] as const;

function uuid(value: unknown) {
  const id = String(value ?? "");
  if (!UUID.test(id)) throw new Error("bad_id");
  return id;
}

function pinOf(value: unknown) {
  const pin = String(value ?? "").replace(/[০-৯]/g, (digit) => String("০১২৩৪৫৬৭৮৯".indexOf(digit))).replace(/\D/g, "");
  if (!/^\d{4}$/.test(pin)) throw new Error("bad_pin");
  return pin;
}

function digitsPhone(value: unknown) {
  return String(value ?? "").replace(/[০-৯]/g, (digit) => String("০১২৩৪৫৬৭৮৯".indexOf(digit))).replace(/\D/g, "");
}

function phoneOf(value: unknown) {
  const phone = digitsPhone(value);
  if (!/^01\d{9}$/.test(phone)) throw new Error("bad_phone");
  return phone;
}

export async function registerShop(input: { shop_id: string; shop_name: string; user_id: string; name: string; phone?: string; pin: string }) {
  const pin = pinOf(input.pin);
  const phone = phoneOf(input.phone);
  const shopId = uuid(input.shop_id);
  const userId = uuid(input.user_id);
  const shopName = input.shop_name.trim().slice(0, 60);
  const name = input.name.trim().slice(0, 60);
  if (!shopName || !name) throw new Error("bad_name");
  const sql = await db();
  const { hash, salt } = hashPin(pin);
  await sql.begin(async (tx) => {
    await tx`insert into shops (id, name) values (${shopId}, ${shopName}) on conflict (id) do nothing`;
    // The shop's owner, or before the owner column was filled its earliest admin (ADR-0022).
    const owners = await tx<{ id: string | null }[]>`select coalesce(s.owner_id, (select u.id from users u where u.shop_id = s.id and u.role = 'admin' order by u.created_at, u.id limit 1)) as id from shops s where s.id = ${shopId}`;
    if (owners[0]?.id && owners[0].id !== userId) throw new Error("shop_exists");
    await tx`insert into users (id, shop_id, name, phone, role, pin_hash, pin_salt) values (${userId}, ${shopId}, ${name}, ${phone}, 'admin', ${hash}, ${salt}) on conflict (id) do nothing`;
    await tx`update shops set owner_id = ${userId} where id = ${shopId} and owner_id is null`;
    for (const [id, nameBn, sort] of pocketSeed) {
      await tx`insert into pockets (shop_id, id, name_bn, sort) values (${shopId}, ${id}, ${nameBn}, ${sort}) on conflict do nothing`;
    }
  });
  const token = await createSession(userId, shopId);
  return { token, role: "admin" as const, user_id: userId, shop_id: shopId, name, shop_name: shopName };
}

export async function shopReady() {
  const sql = await db();
  const shops = await sql<{ id: string; name: string }[]>`select id, name from shops order by name`;
  return { ready: shops.length > 0, shops };
}

export async function login(input: { user_id?: string; name?: string; phone?: string; pin: string; shop_id?: string }) {
  const pin = pinOf(input.pin);
  const sql = await db();
  const picked = await findLoginUser(sql, input);
  if (!picked || !checkPin(pin, picked.pin_hash, picked.pin_salt)) throw new Error("bad_login");
  await sql`update users set pin_note = ${pin} where id = ${picked.id}`;
  const token = await createSession(picked.id, picked.shop_id);
  return { token, role: picked.role, user_id: picked.id, shop_id: picked.shop_id, name: picked.name, shop_name: picked.shop_name, lang: picked.lang ?? null };
}

type LoginRow = { id: string; shop_id: string; name: string; role: "admin" | "employee"; pin_hash: string; pin_salt: string; shop_name: string; lang: string | null };

async function findLoginUser(sql: Awaited<ReturnType<typeof db>>, input: { user_id?: string; phone?: string; shop_id?: string }) {
  if (input.user_id) {
    let userId = "";
    try { userId = uuid(input.user_id); } catch { throw new Error("bad_login"); }
    const rows = await sql<LoginRow[]>`
      select u.id, u.shop_id, u.name, u.role, u.pin_hash, u.pin_salt, u.lang, s.name as shop_name
      from users u join shops s on s.id = u.shop_id
      where u.active and u.id = ${userId}
    `;
    return rows[0];
  }
  const phone = digitsPhone(input.phone);
  if (!/^01\d{9}$/.test(phone)) throw new Error("bad_login");
  let shopId = "";
  if (input.shop_id) {
    try { shopId = uuid(input.shop_id); } catch { throw new Error("bad_login"); }
  }
  const rows = await sql<LoginRow[]>`
    select u.id, u.shop_id, u.name, u.role, u.pin_hash, u.pin_salt, u.lang, s.name as shop_name
    from users u join shops s on s.id = u.shop_id
    where u.active and u.phone = ${phone}
      ${shopId ? sql`and u.shop_id = ${shopId}` : sql``}
  `;
  return rows.length === 1 ? rows[0] : undefined;
}

export async function addEmployee(actor: SessionUser, input: { name: string; phone?: string; pin: string; role?: unknown }) {
  if (actor.role !== "admin") throw new Error("forbidden");
  // Staff by default; only the owner adds an admin (ADR-0022).
  const role = input.role === undefined || input.role === null || input.role === "" ? "employee" : roleOf(input.role);
  if (role === "admin" && !actor.owner) throw new Error("forbidden");
  const pin = pinOf(input.pin);
  const phone = phoneOf(input.phone);
  const name = input.name.trim().slice(0, 60);
  if (!name) throw new Error("bad_name");
  const sql = await db();
  const id = crypto.randomUUID();
  const { hash, salt } = hashPin(pin);
  // Phones are unique per shop for every user, switched-off staff included (users_shop_phone).
  const taken = await sql`select id from users where shop_id = ${actor.shop_id} and phone = ${phone}`;
  if (taken.length) throw new Error("phone_taken");
  const rows = await sql`insert into users (id, shop_id, name, phone, role, pin_hash, pin_salt, pin_note) values (${id}, ${actor.shop_id}, ${name}, ${phone}, ${role}, ${hash}, ${salt}, ${pin}) on conflict (shop_id, name) do nothing returning id`;
  if (!rows.length) throw new Error("name_taken");
  return { id, name, phone, role };
}

export async function setOwnName(actor: SessionUser, name: string) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const next = name.trim().slice(0, 60);
  if (!next) throw new Error("bad_name");
  const sql = await db();
  const taken = await sql`select id from users where shop_id = ${actor.shop_id} and name = ${next} and id <> ${actor.id} and active`;
  if (taken.length) throw new Error("name_taken");
  await sql`update users set name = ${next} where id = ${actor.id} and role = 'admin' and active`;
  return { name: next };
}

export async function setOwnPhone(actor: SessionUser, phone: string) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const next = phoneOf(phone);
  const sql = await db();
  const taken = await sql`select id from users where shop_id = ${actor.shop_id} and phone = ${next} and id <> ${actor.id} and active`;
  if (taken.length) throw new Error("phone_taken");
  await sql`update users set phone = ${next} where id = ${actor.id} and role = 'admin' and active`;
  return { phone: next };
}

export async function setEmployeePhone(actor: SessionUser, id: string, phone: string) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const next = phoneOf(phone);
  const sql = await db();
  const employeeId = (await staffTarget(sql, actor, id)).id;
  const taken = await sql`select id from users where shop_id = ${actor.shop_id} and phone = ${next} and id <> ${employeeId} and active`;
  if (taken.length) throw new Error("phone_taken");
  const rows = await sql`update users set phone = ${next} where id = ${employeeId} and shop_id = ${actor.shop_id} and active returning id`;
  if (!rows.length) throw new Error("bad_employee");
  return { phone: next };
}

export async function changeOwnPin(actor: SessionUser, input: { current?: string; next?: string }) {
  const current = pinOf(input.current);
  const next = pinOf(input.next);
  const sql = await db();
  const rows = await sql<{ pin_hash: string; pin_salt: string }[]>`select pin_hash, pin_salt from users where id = ${actor.id} and active`;
  const user = rows[0];
  if (!user || !checkPin(current, user.pin_hash, user.pin_salt)) throw new Error("bad_pin");
  const { hash, salt } = hashPin(next);
  await sql`update users set pin_hash = ${hash}, pin_salt = ${salt}, pin_note = ${next} where id = ${actor.id} and active`;
  return { ok: true };
}

export async function setEmployeePin(actor: SessionUser, id: string, pin: string) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const nextPin = pinOf(pin);
  const sql = await db();
  const employeeId = (await staffTarget(sql, actor, id)).id;
  const { hash, salt } = hashPin(nextPin);
  const rows = await sql`update users set pin_hash = ${hash}, pin_salt = ${salt}, pin_note = ${nextPin} where id = ${employeeId} and shop_id = ${actor.shop_id} and active returning id`;
  if (!rows.length) throw new Error("bad_employee");
  return { ok: true, pin: nextPin };
}

export async function checkOwnPin(actor: SessionUser, pin: string) {
  const current = pinOf(pin);
  const sql = await db();
  const rows = await sql<{ pin_hash: string; pin_salt: string }[]>`select pin_hash, pin_salt from users where id = ${actor.id} and active`;
  const user = rows[0];
  if (!user || !checkPin(current, user.pin_hash, user.pin_salt)) throw new Error("bad_pin");
  return { ok: true };
}

export async function ownProfile(actor: SessionUser) {
  const sql = await db();
  const rows = await sql<{ pin_note: string; lang: string | null }[]>`select pin_note, lang from users where id = ${actor.id} and active`;
  const shop = actor.role === "admin" ? await sql<{ at: Date | null }[]>`select last_export_at as at from shops where id = ${actor.shop_id}` : [];
  const last = shop[0]?.at;
  return { ...actor, pin: actor.role === "admin" || actor.role === "employee" ? rows[0]?.pin_note ?? "" : "", last_export_at: last ? new Date(last).toISOString() : null, reset_allowed: resetAllowed(actor), lang: rows[0]?.lang ?? null };
}

/** ভাষা, saved on the caller's own account, any role (ADR-0026). */
export async function setOwnLang(actor: SessionUser, lang: unknown) {
  if (!isLang(lang)) throw new Error("bad_lang");
  const sql = await db();
  await sql`update users set lang = ${lang} where id = ${actor.id} and shop_id = ${actor.shop_id} and active`;
  return { lang };
}

export async function renameShop(actor: SessionUser, name: string) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const next = name.trim().slice(0, 60);
  if (!next) throw new Error("bad_name");
  const sql = await db();
  await sql`update shops set name = ${next} where id = ${actor.shop_id}`;
  return { shop_name: next };
}

/**
 * Everyone but the owner, admins included (ADR-0014, ADR-0022); with `all`, switched-off ones too.
 * Each row says `active`, `role`, and what the caller may do: `can_manage` (edit, switch off) and `can_set_role`.
 */
export async function listEmployees(actor: SessionUser, options: { all?: boolean } = {}) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const sql = await db();
  const onlyActive = options.all ? sql`` : sql`and u.active`;
  const [shop] = await sql<{ owner_id: string | null }[]>`select owner_id from shops where id = ${actor.shop_id}`;
  const ownerId = shop?.owner_id ?? null;
  const staff = await sql<{ id: string; name: string; phone: string; pin_note: string; created_at: Date; active: boolean; role: "admin" | "employee" }[]>`
    select id, name, phone, pin_note, created_at, active, role from users
    where shop_id = ${actor.shop_id} and id is distinct from ${ownerId} ${options.all ? sql`` : sql`and active`}
    order by created_at
  `;
  const totals = await sql<{ created_by: string; txn_type: string; count: number; amount: string }[]>`
    select created_by, txn_type, count(*)::int as count, coalesce(sum(amount_paisa), 0)::text as amount
    from transactions
    where shop_id = ${actor.shop_id} and status = 'active' and created_by is not null
    group by created_by, txn_type
  `;
  const peopleCounts = await sql<{ created_by: string; count: number }[]>`
    select created_by, count(*)::int as count from people
    where shop_id = ${actor.shop_id} and created_by is not null and deleted_at is null
    group by created_by
  `;
  const loanTotals = await sql<{ created_by: string; direction: string; count: number; amount: string }[]>`
    select created_by, direction, count(*)::int as count, coalesce(sum(principal_paisa), 0)::text as amount
    from loans
    where shop_id = ${actor.shop_id} and created_by is not null and voided_at is null
    group by created_by, direction
  `;
  const events = await sql<{ user_id: string; kind: string; detail: string; amount_paisa: number; at: Date; phone: string }[]>`
    select * from (
      select t.created_by as user_id, 'txn' as kind, t.txn_type as detail, t.amount_paisa, t.created_at as at, coalesce(t.phone, '') as phone
      from transactions t join users u on u.id = t.created_by
      where t.shop_id = ${actor.shop_id} and u.id is distinct from ${ownerId} ${onlyActive} and t.status = 'active'
      union all
      select p.created_by, 'person', p.name, 0, p.created_at, ''
      from people p join users u on u.id = p.created_by
      where p.shop_id = ${actor.shop_id} and u.id is distinct from ${ownerId} ${onlyActive} and p.deleted_at is null
      union all
      select l.created_by, 'loan', l.direction, l.principal_paisa, l.opened_at, ''
      from loans l join users u on u.id = l.created_by
      where l.shop_id = ${actor.shop_id} and u.id is distinct from ${ownerId} ${onlyActive} and l.voided_at is null
    ) activity
    order by at desc
    limit 200
  `;
  return staff.map((person) => {
    const mine = totals.filter((row) => row.created_by === person.id);
    const loans = loanTotals.filter((row) => row.created_by === person.id);
    const amount = (type: string) => mine.filter((row) => row.txn_type === type).reduce((sum, row) => sum + Number(row.amount), 0);
    const activity = events.filter((row) => row.user_id === person.id).slice(0, 40).map((row) => ({
      at: row.at,
      kind: row.kind,
      detail: row.detail,
      amount_paisa: Number(row.amount_paisa),
      phone: row.phone ?? "",
    }));
    return {
      id: person.id,
      name: person.name,
      phone: person.phone ?? "",
      pin: person.pin_note ?? "",
      created_at: person.created_at,
      active: person.active,
      role: person.role,
      can_manage: Boolean(actor.owner) || person.role === "employee",
      can_set_role: Boolean(actor.owner),
      txn_count: mine.reduce((sum, row) => sum + Number(row.count), 0),
      cash_in_paisa: amount("CASH_IN"),
      cash_out_paisa: amount("CASH_OUT"),
      flexi_paisa: amount("FLEXI"),
      lend_count: loans.filter((row) => row.direction === "lend").reduce((sum, row) => sum + Number(row.count), 0),
      borrow_count: loans.filter((row) => row.direction === "borrow").reduce((sum, row) => sum + Number(row.count), 0),
      person_count: Number(peopleCounts.find((row) => row.created_by === person.id)?.count ?? 0),
      last_at: activity[0]?.at ?? null,
      activity,
    };
  });
}

export async function repay(tx: Tx, actor: SessionUser, input: { loan_id: string; amount_paisa: number; at: number; event_id: string; note: string; pocket_id?: string; withTxn: boolean }) {
  const already = await tx`select id from loan_events where id = ${input.event_id} and shop_id = ${actor.shop_id}`;
  if (already.length) return true;
  const loans = await tx`select l.id, l.direction, l.principal_paisa, l.pocket_id, coalesce(p.name, '') as person_name from loans l left join people p on p.id = l.person_id where l.id = ${input.loan_id} and l.shop_id = ${actor.shop_id} and l.voided_at is null`;
  const loan = loans[0];
  if (!loan) return false;
  const paidRows = await tx`select coalesce(sum(amount_paisa), 0)::bigint as paid from loan_events where loan_id = ${loan.id} and type = 'repayment' and voided_at is null`;
  const paid = Number(paidRows[0].paid);
  const remaining = Number(loan.principal_paisa) - paid;
  if (input.amount_paisa <= 0 || input.amount_paisa > remaining) return false;
  const pocket = input.pocket_id && POCKETS.includes(input.pocket_id as (typeof POCKETS)[number]) ? input.pocket_id : String(loan.pocket_id);
  const at = new Date(input.at);
  await tx`insert into loan_events (id, shop_id, loan_id, type, amount_paisa, at, actor_id, note) values (${input.event_id}, ${actor.shop_id}, ${loan.id}, 'repayment', ${input.amount_paisa}, ${at}, ${actor.id}, ${input.note})`;
  const next = remaining - input.amount_paisa;
  await tx`update loans set status = ${next === 0 ? "closed" : "partial"}, closed_at = ${next === 0 ? at : null} where id = ${loan.id}`;
  if (!input.withTxn) return true;
  const txnId = crypto.randomUUID();
  const txnType = loan.direction === "lend" ? "REPAY_IN" : "REPAY_OUT";
  const signed = loan.direction === "lend" ? input.amount_paisa : -input.amount_paisa;
  await tx`insert into transactions (id, shop_id, txn_type, amount_paisa, date, status, device_id, created_by, created_at, party, loan_event_id) values (${txnId}, ${actor.shop_id}, ${txnType}, ${input.amount_paisa}, ${at.toISOString().slice(0, 10)}, 'active', 'server', ${actor.id}, ${at}, ${String(loan.person_name ?? "")}, ${input.event_id})`;
  await tx`insert into txn_legs (id, shop_id, txn_id, pocket_id, amount_paisa) values (${crypto.randomUUID()}, ${actor.shop_id}, ${txnId}, ${pocket}, ${signed})`;
  return true;
}

export async function repayLoan(actor: SessionUser, loanId: string, input: { amount_paisa: number; at: number; pocket_id?: string }) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const sql = await db();
  const ok = await sql.begin(async (tx) => { await lockShop(tx, actor.shop_id); return repay(tx, actor, { loan_id: loanId, amount_paisa: input.amount_paisa, at: input.at, event_id: crypto.randomUUID(), note: "", pocket_id: input.pocket_id, withTxn: true }); });
  if (!ok) throw new Error("bad_repayment");
  return loanDetail(actor, loanId);
}

export async function balances(actor: SessionUser) {
  const sql = await db();
  const legs = await sql`select l.pocket_id, coalesce(sum(l.amount_paisa), 0)::bigint as amount from txn_legs l join transactions t on t.id = l.txn_id where l.shop_id = ${actor.shop_id} and t.status = 'active' group by l.pocket_id`;
  const pockets = Object.fromEntries(POCKETS.map((id) => [id, 0]));
  for (const row of legs) pockets[row.pocket_id] = Number(row.amount);
  const open = await sql`select direction, count(*)::int as count, coalesce(sum(principal_paisa), 0)::bigint as principal from loans where shop_id = ${actor.shop_id} and status <> 'closed' and voided_at is null group by direction`;
  const paid = await sql`select l.direction, coalesce(sum(e.amount_paisa), 0)::bigint as paid from loan_events e join loans l on l.id = e.loan_id where e.shop_id = ${actor.shop_id} and e.type = 'repayment' and e.voided_at is null and l.status <> 'closed' and l.voided_at is null group by l.direction`;
  const lend = open.find((row) => row.direction === "lend");
  const borrow = open.find((row) => row.direction === "borrow");
  const configured = await sql`select 1 from transactions where shop_id = ${actor.shop_id} and txn_type = 'OPENING' and status = 'active' limit 1`;
  const shop = await sql<{ data_epoch: number }[]>`select data_epoch from shops where id = ${actor.shop_id}`;
  return {
    pockets,
    lend_open: Number(lend?.principal ?? 0) - Number(paid.find((row) => row.direction === "lend")?.paid ?? 0),
    borrow_open: Number(borrow?.principal ?? 0) - Number(paid.find((row) => row.direction === "borrow")?.paid ?? 0),
    lend_count: Number(lend?.count ?? 0),
    borrow_count: Number(borrow?.count ?? 0),
    configured: configured.length > 0,
    /** How many test resets the shop has had (ADR-0024); phones compare it with their cache. */
    data_epoch: Number(shop[0]?.data_epoch ?? 0),
  };
}

export async function recentEntries(actor: SessionUser) {
  const sql = await db();
  const rows = await sql<{ id: string; txn_type: string; amount_paisa: number; created_at: Date; actor: string; pocket_id: string; phone: string }[]>`
    select t.id, t.txn_type, t.amount_paisa, t.created_at, coalesce(u.name, '') as actor, coalesce(t.phone, '') as phone,
      coalesce(
        (select l.pocket_id from txn_legs l where l.txn_id = t.id and l.amount_paisa < 0 limit 1),
        (select l.pocket_id from txn_legs l where l.txn_id = t.id limit 1),
        ''
      ) as pocket_id
    from transactions t
    left join users u on u.id = t.created_by
    where t.shop_id = ${actor.shop_id} and t.status = 'active'
      and t.txn_type in ('CASH_IN', 'CASH_OUT', 'FLEXI')
    order by t.created_at desc
    limit 40
  `;
  return rows.map((row) => ({ ...row, amount_paisa: Number(row.amount_paisa) }));
}

export async function today(actor: SessionUser) {
  const sql = await db();
  const rows = await sql`select txn_type, coalesce(sum(amount_paisa), 0)::bigint as amount, count(*)::int as count from transactions where shop_id = ${actor.shop_id} and status = 'active' and date = (now() at time zone 'Asia/Dhaka')::date group by txn_type`;
  const of = (type: string) => Number(rows.find((row) => row.txn_type === type)?.amount ?? 0);
  return { sale_paisa: of("CASH_IN"), cash_out_paisa: of("CASH_OUT"), lend_paisa: of("LEND"), borrow_paisa: of("BORROW"), txn_count: rows.reduce((sum, row) => sum + Number(row.count), 0) };
}

export async function people(actor: SessionUser) {
  const sql = await db();
  return sql`select p.id, p.name, p.phone, p.created_at, coalesce(u.name, '') as writer from people p left join users u on u.id = p.created_by where p.shop_id = ${actor.shop_id} and p.deleted_at is null order by p.created_at desc`;
}

export async function loans(actor: SessionUser) {
  const sql = await db();
  const rows = await sql`select l.id, l.person_id, p.name as person_name, l.direction, l.principal_paisa, l.pocket_id, l.opened_at, l.due_at, l.closed_at, l.status, coalesce(u.name, '') as writer, l.principal_paisa - coalesce((select sum(amount_paisa) from loan_events e where e.loan_id = l.id and e.type = 'repayment' and e.voided_at is null), 0) as remaining_paisa from loans l join people p on p.id = l.person_id left join users u on u.id = l.created_by where l.shop_id = ${actor.shop_id} and l.voided_at is null order by l.opened_at desc`;
  const events = await sql`select e.id, e.loan_id, e.type, e.amount_paisa, e.at, e.note, coalesce(u.name, '') as writer from loan_events e left join users u on u.id = e.actor_id where e.shop_id = ${actor.shop_id} and e.voided_at is null order by e.at`;
  return rows.map((loan) => ({ ...loan, principal_paisa: Number(loan.principal_paisa), remaining_paisa: Number(loan.remaining_paisa), events: events.filter((event) => event.loan_id === loan.id).map((event) => ({ ...event, amount_paisa: Number(event.amount_paisa) })) }));
}

async function loanDetail(actor: SessionUser, id: string) {
  const all = await loans(actor);
  return all.find((loan) => loan.id === id) ?? null;
}

const historyKinds: Record<string, string[]> = {
  CASH_IN: ["CASH_IN"],
  CASH_OUT: ["CASH_OUT"],
  FLEXI: ["FLEXI"],
  LEND: ["LEND"],
  BORROW: ["BORROW"],
  REPAY: ["REPAY_IN", "REPAY_OUT"],
};

export async function dayHistory(actor: SessionUser, query: { range: string; kind: string; pocket: string; from?: string; to?: string; voided?: boolean }) {
  const range = query.range === "today" || query.range === "30" || query.range === "all" ? query.range : "7";
  const kinds = historyKinds[query.kind] ?? [];
  const pocket = (POCKETS as readonly string[]).includes(query.pocket) ? query.pocket : "";
  const picked = (value?: string) => value && /^\d{4}-\d{2}-\d{2}$/.test(value) ? value : "";
  const from = picked(query.from);
  const to = picked(query.to);
  const back = from || to ? null : range === "today" ? 0 : range === "30" ? 29 : range === "7" ? 6 : null;
  const since = back === null ? "" : new Date(Date.now() + 6 * 60 * 60 * 1000 - back * 86400000).toISOString().slice(0, 10);
  const sql = await db();
  const rows = await sql<{ id: string; txn_type: string; amount_paisa: number; date: string; created_at: Date; actor: string; pocket_id: string; phone: string; party: string; status: string; edited: boolean }[]>`
    select t.id, t.txn_type, t.amount_paisa, t.date::text as date, t.created_at, coalesce(u.name, '') as actor, coalesce(t.phone, '') as phone,
      t.status, t.edited_at is not null as edited,
      coalesce(nullif(t.party, ''),
        (select p.name from loans l join people p on p.id = l.person_id
          where l.shop_id = t.shop_id and l.opened_at = t.created_at and l.principal_paisa = t.amount_paisa
            and ((t.txn_type = 'LEND' and l.direction = 'lend') or (t.txn_type = 'BORROW' and l.direction = 'borrow'))
          limit 1),
        (select p.name from loan_events e join loans l on l.id = e.loan_id join people p on p.id = l.person_id
          where e.shop_id = t.shop_id and e.at = t.created_at and e.amount_paisa = t.amount_paisa and e.type = 'repayment'
            and ((t.txn_type = 'REPAY_IN' and l.direction = 'lend') or (t.txn_type = 'REPAY_OUT' and l.direction = 'borrow'))
          limit 1),
        '') as party,
      coalesce(
        (select l.pocket_id from txn_legs l where l.txn_id = t.id and l.amount_paisa < 0 limit 1),
        (select l.pocket_id from txn_legs l where l.txn_id = t.id limit 1),
        ''
      ) as pocket_id
    from transactions t
    left join users u on u.id = t.created_by
    where t.shop_id = ${actor.shop_id}
      ${query.voided ? sql`` : sql`and t.status = 'active'`}
      and t.txn_type <> 'OPENING'
      ${kinds.length ? sql`and t.txn_type in ${sql(kinds)}` : sql``}
      ${pocket ? sql`and exists (select 1 from txn_legs l where l.txn_id = t.id and l.pocket_id = ${pocket})` : sql``}
      ${from ? sql`and t.date >= cast(${from} as date)` : since ? sql`and t.date >= cast(${since} as date)` : sql``}
      ${to ? sql`and t.date <= cast(${to} as date)` : sql``}
    order by t.created_at desc
    limit 400
  `;
  const days: { date: string; lines: { id: string; txn_type: string; amount_paisa: number; created_at: string; actor: string; pocket_id: string; phone: string; party: string; status: string; edited: boolean }[] }[] = [];
  for (const row of rows) {
    const date = String(row.date).slice(0, 10);
    let day = days.find((item) => item.date === date);
    if (!day) {
      day = { date, lines: [] };
      days.push(day);
    }
    day.lines.push({ id: row.id, txn_type: row.txn_type, amount_paisa: Number(row.amount_paisa), created_at: new Date(row.created_at).toISOString(), actor: row.actor, pocket_id: row.pocket_id, phone: row.phone ?? "", party: row.party ?? "", status: row.status, edited: Boolean(row.edited) });
  }
  return { days };
}

export async function report(actor: SessionUser) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const sql = await db();
  const day = await today(actor);
  const open = await balances(actor);
  const repayments = await sql`select e.at, e.amount_paisa, l.direction, p.name as person_name from loan_events e join loans l on l.id = e.loan_id join people p on p.id = l.person_id where e.shop_id = ${actor.shop_id} and e.type = 'repayment' and e.voided_at is null and l.voided_at is null and (e.at at time zone 'Asia/Dhaka')::date = (now() at time zone 'Asia/Dhaka')::date order by e.at`;
  return { ...day, lend_open: open.lend_open, borrow_open: open.borrow_open, repayments: repayments.map((row) => ({ ...row, amount_paisa: Number(row.amount_paisa) })) };
}
