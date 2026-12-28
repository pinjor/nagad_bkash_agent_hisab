// @vitest-environment node
// The owner and the admins they choose (ADR-0022, BR-26, BR-37).
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import type { SessionUser } from "../auth";
import { db, type Sql } from "../db";
import { itDatabase, seedShop } from "./harness";

const url = await itDatabase("staff_roles");

describe.skipIf(!url)("owner and admins (ADR-0022)", () => {
  let sql: Sql;
  let staffApi: typeof import("../staff");
  let ledger: typeof import("../ledger");
  let auth: typeof import("../auth");
  beforeAll(async () => {
    sql = await db();
    staffApi = await import("../staff");
    ledger = await import("../ledger");
    auth = await import("../auth");
  });
  afterAll(async () => { await sql?.end({ timeout: 1 }); });

  /** A seeded shop plus a second admin (not the owner) and a second employee. */
  async function shop(tag: string) {
    const seeded = await seedShop(sql, tag);
    const admin: SessionUser = { ...seeded.owner, id: crypto.randomUUID(), name: `অ্যাডমিন ${tag}`, owner: false };
    const other: SessionUser = { ...seeded.staff, id: crypto.randomUUID(), name: `রহিম ${tag}` };
    for (const user of [admin, other]) {
      await sql`insert into users (id, shop_id, name, role, pin_hash, pin_salt) values (${user.id}, ${user.shop_id}, ${user.name}, ${user.role}, 'x', 'x')`;
    }
    return { ...seeded, admin, other };
  }
  const roleOf = async (id: string) => (await sql<{ role: string }[]>`select role from users where id = ${id}`)[0]?.role;
  type Row = { id: string; role: string; can_manage: boolean; can_set_role: boolean };
  const list = async (actor: SessionUser) => (await ledger.listEmployees(actor, { all: true })) as unknown as Row[];

  it("the owner makes an employee admin and back; the list says who may do what", async () => {
    const { owner, staff } = await shop("r1");
    expect(await staffApi.setEmployeeRole(owner, staff.id, "admin")).toEqual({ role: "admin" });
    expect(await roleOf(staff.id)).toBe("admin");
    expect((await list(owner)).find((r) => r.id === staff.id)).toMatchObject({ role: "admin", can_manage: true, can_set_role: true });
    expect(await staffApi.setEmployeeRole(owner, staff.id, "employee")).toEqual({ role: "employee" });
    expect(await roleOf(staff.id)).toBe("employee");
  });

  it("the list holds admins and employees, never the owner", async () => {
    const { owner, admin, staff, other } = await shop("r2");
    const ids = (await list(owner)).map((r) => r.id);
    expect(ids).toEqual(expect.arrayContaining([admin.id, staff.id, other.id]));
    expect(ids).not.toContain(owner.id);
    const seen = await list(admin);
    expect(seen.find((r) => r.id === admin.id)).toMatchObject({ role: "admin", can_manage: false, can_set_role: false });
    expect(seen.find((r) => r.id === staff.id)).toMatchObject({ role: "employee", can_manage: true, can_set_role: false });
  });

  it("an admin who isn't the owner can't touch the owner or another admin", async () => {
    const { owner, admin, staff } = await shop("r3");
    await staffApi.setEmployeeRole(owner, staff.id, "admin");
    for (const target of [owner.id, staff.id]) {
      const refused = /forbidden|bad_employee/;
      await expect(staffApi.setEmployeeName(admin, target, "নতুন")).rejects.toThrow(refused);
      await expect(ledger.setEmployeePhone(admin, target, "01733333333")).rejects.toThrow(refused);
      await expect(ledger.setEmployeePin(admin, target, "4321")).rejects.toThrow(refused);
      await expect(staffApi.setEmployeeActive(admin, target, false)).rejects.toThrow(refused);
      await expect(staffApi.setEmployeeRole(admin, target, "employee")).rejects.toThrow(refused);
    }
    expect(await roleOf(staff.id)).toBe("admin");
    const [row] = await sql<{ active: boolean; name: string }[]>`select active, name from users where id = ${owner.id}`;
    expect(row).toMatchObject({ active: true, name: owner.name });
  });

  it("nobody changes the owner's row through the staff routes", async () => {
    const { owner } = await shop("r4");
    await expect(staffApi.setEmployeeActive(owner, owner.id, false)).rejects.toThrow("bad_employee");
    await expect(staffApi.setEmployeeRole(owner, owner.id, "employee")).rejects.toThrow("bad_employee");
  });

  it("an admin manages employees", async () => {
    const { admin, other } = await shop("r5");
    expect(await staffApi.setEmployeeName(admin, other.id, "করিম r5")).toEqual({ name: "করিম r5" });
    expect(await staffApi.setEmployeeActive(admin, other.id, false)).toEqual({ active: false });
  });

  it("only the owner adds an admin; a bad role is bad_role", async () => {
    const { owner, admin } = await shop("r6");
    await expect(ledger.addEmployee(admin, { name: "নতুন r6", phone: "01722222222", pin: "1234", role: "admin" })).rejects.toThrow("forbidden");
    await expect(ledger.addEmployee(owner, { name: "নতুন r6", phone: "01722222222", pin: "1234", role: "boss" })).rejects.toThrow("bad_role");
    const added = await ledger.addEmployee(owner, { name: "নতুন r6", phone: "01722222222", pin: "1234", role: "admin" });
    expect(added.role).toBe("admin");
    expect(await roleOf(added.id)).toBe("admin");
    const plain = await ledger.addEmployee(admin, { name: "সাধারণ r6", phone: "01733333333", pin: "1234" });
    expect(await roleOf(plain.id)).toBe("employee");
  });

  it("a session knows whether it is the owner's", async () => {
    const { owner, admin } = await shop("r7");
    for (const [user, expected] of [[owner, true], [admin, false]] as const) {
      const token = await auth.createSession(user.id, user.shop_id);
      const me = await auth.userFromRequest(new Request("http://x/api/me", { headers: { authorization: `Bearer ${token}` } }));
      expect(me?.owner).toBe(expected);
    }
  });

  it("the backup file names the owner মালিক and other admins অ্যাডমিন", async () => {
    const { owner, admin, staff } = await shop("r9");
    const sheets = await (await import("../export")).exportSheets(admin);
    const rows = sheets.find((s) => s.name === "কর্মচারী")?.rows ?? [];
    const roleFor = (name: string) => rows.find((r) => r[0] === name)?.[2];
    expect([roleFor(owner.name), roleFor(admin.name), roleFor(staff.name)]).toEqual(["মালিক", "অ্যাডমিন", "কর্মচারী"]);
  });

  it("the schema backfills each shop's owner with its earliest admin", async () => {
    const { shop_id, owner } = await shop("r8");
    await sql`update shops set owner_id = null where id = ${shop_id}`;
    await sql.unsafe(readFileSync(resolve(process.cwd(), "server/sql/001_init.sql"), "utf8"));
    expect((await sql<{ owner_id: string }[]>`select owner_id from shops where id = ${shop_id}`)[0]?.owner_id).toBe(owner.id);
  });
});
