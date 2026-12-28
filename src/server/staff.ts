import type { SessionUser } from "./auth";
import { db, type Sql } from "./db";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export type StaffRole = "admin" | "employee";

function employeeId(value: unknown) {
  const id = String(value ?? "");
  if (!UUID.test(id)) throw new Error("bad_employee");
  return id;
}

/** `admin` or `employee`; anything else is bad_role (ADR-0022). */
export function roleOf(value: unknown): StaffRole {
  if (value === "admin" || value === "employee") return value;
  throw new Error("bad_role");
}

/**
 * The user a staff route may change (ADR-0014, ADR-0022): anyone in the actor's shop except
 * the owner. Another admin's row only for the owner. Staff may change nobody.
 */
export async function staffTarget(sql: Sql, actor: SessionUser, id: unknown) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const staffId = employeeId(id);
  const rows = await sql<{ role: StaffRole }[]>`
    select u.role from users u join shops s on s.id = u.shop_id
    where u.id = ${staffId} and u.shop_id = ${actor.shop_id} and u.id is distinct from s.owner_id`;
  const row = rows[0];
  if (!row) throw new Error("bad_employee");
  if (row.role === "admin" && !actor.owner) throw new Error("forbidden");
  return { id: staffId, role: row.role };
}

/** Renames an active staff member (ADR-0014). Names stay unique in the shop, switched-off staff included. */
export async function setEmployeeName(actor: SessionUser, id: string, name: string) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const next = String(name ?? "").trim().slice(0, 60);
  if (!next) throw new Error("bad_name");
  const sql = await db();
  const target = await staffTarget(sql, actor, id);
  const taken = await sql`select id from users where shop_id = ${actor.shop_id} and name = ${next} and id <> ${target.id}`;
  if (taken.length) throw new Error("name_taken");
  const rows = await sql`update users set name = ${next} where id = ${target.id} and shop_id = ${actor.shop_id} and active returning id`;
  if (!rows.length) throw new Error("bad_employee");
  return { name: next };
}

/**
 * Switches a staff member off or back on (ADR-0014). Off: they can't log in and every
 * session of theirs ends now; their entries stay. Nothing is deleted.
 */
export async function setEmployeeActive(actor: SessionUser, id: string, active: boolean) {
  const sql = await db();
  const target = await staffTarget(sql, actor, id);
  const rows = await sql`update users set active = ${active} where id = ${target.id} and shop_id = ${actor.shop_id} returning id`;
  if (!rows.length) throw new Error("bad_employee");
  if (!active) await sql`delete from sessions where user_id = ${target.id} and shop_id = ${actor.shop_id}`;
  return { active };
}

/** The owner makes an active staff member admin or employee (ADR-0022). Their sessions stay; the role is read on every request. */
export async function setEmployeeRole(actor: SessionUser, id: string, role: unknown) {
  if (actor.role !== "admin" || !actor.owner) throw new Error("forbidden");
  const next = roleOf(role);
  const sql = await db();
  const target = await staffTarget(sql, actor, id);
  const rows = await sql`update users set role = ${next} where id = ${target.id} and shop_id = ${actor.shop_id} and active returning id`;
  if (!rows.length) throw new Error("bad_employee");
  return { role: next };
}
