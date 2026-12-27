import type { SessionUser } from "./auth";
import { db } from "./db";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

function employeeId(value: unknown) {
  const id = String(value ?? "");
  if (!UUID.test(id)) throw new Error("bad_employee");
  return id;
}

/** Owner renames an active employee (ADR-0014). Names stay unique in the shop, switched-off staff included. */
export async function setEmployeeName(actor: SessionUser, id: string, name: string) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const next = String(name ?? "").trim().slice(0, 60);
  if (!next) throw new Error("bad_name");
  const staffId = employeeId(id);
  const sql = await db();
  const taken = await sql`select id from users where shop_id = ${actor.shop_id} and name = ${next} and id <> ${staffId}`;
  if (taken.length) throw new Error("name_taken");
  const rows = await sql`update users set name = ${next} where id = ${staffId} and shop_id = ${actor.shop_id} and role = 'employee' and active returning id`;
  if (!rows.length) throw new Error("bad_employee");
  return { name: next };
}

/**
 * Owner switches an employee off or back on (ADR-0014). Off: they can't log in and every
 * session of theirs ends now; their entries stay. Nothing is deleted.
 */
export async function setEmployeeActive(actor: SessionUser, id: string, active: boolean) {
  if (actor.role !== "admin") throw new Error("forbidden");
  const staffId = employeeId(id);
  const sql = await db();
  const rows = await sql`update users set active = ${active} where id = ${staffId} and shop_id = ${actor.shop_id} and role = 'employee' returning id`;
  if (!rows.length) throw new Error("bad_employee");
  if (!active) await sql`delete from sessions where user_id = ${staffId} and shop_id = ${actor.shop_id}`;
  return { active };
}
