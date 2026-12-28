import { beforeEach, describe, expect, it, vi } from "vitest";
import type { SessionUser } from "./auth";

// A stand-in for postgres.js: records each query's text and answers from a queue.
const state = vi.hoisted(() => ({ queries: [] as string[], answers: [] as unknown[][] }));
vi.mock("./db", () => {
  const sql = (strings: TemplateStringsArray) => {
    state.queries.push(strings.join("?").replace(/\s+/g, " ").trim());
    return Promise.resolve(state.answers.shift() ?? []);
  };
  return { db: async () => sql };
});

import { roleOf, setEmployeeActive, setEmployeeName, setEmployeeRole } from "./staff";

const ID = "6f1c2d3e-4b5a-4c6d-8e7f-0a1b2c3d4e5f";
const owner: SessionUser = { id: "a1", shop_id: "s1", name: "মালিক", phone: "01711111111", role: "admin", shop_name: "দোকান" };
const staff: SessionUser = { ...owner, id: "e1", role: "employee" };

beforeEach(() => { state.queries = []; state.answers = []; });

describe("staff name", () => {
  it("an employee can't rename staff", async () => {
    await expect(setEmployeeName(staff, ID, "রহিম")).rejects.toThrow("forbidden");
    expect(state.queries).toEqual([]);
  });

  it("an empty name is bad_name; a bad id is bad_employee", async () => {
    await expect(setEmployeeName(owner, ID, "   ")).rejects.toThrow("bad_name");
    await expect(setEmployeeName(owner, "x", "রহিম")).rejects.toThrow("bad_employee");
  });

  it("a name another user of the shop has is name_taken, switched off or not", async () => {
    state.answers = [[{ role: "employee" }], [{ id: "other" }]];
    await expect(setEmployeeName(owner, ID, "করিম")).rejects.toThrow("name_taken");
    expect(state.queries[1]).not.toContain("active");
  });

  it("renames an active employee of this shop, trimmed to 60 characters", async () => {
    state.answers = [[{ role: "employee" }], [], [{ id: ID }]];
    const long = ` ${"ক".repeat(70)} `;
    expect(await setEmployeeName(owner, ID, long)).toEqual({ name: "ক".repeat(60) });
    expect(state.queries[0]).toMatch(/u\.id is distinct from s\.owner_id/);
    expect(state.queries[2]).toMatch(/update users set name = \? where id = \? and shop_id = \? and active/);
  });

  it("the owner, another shop's user or a missing id is bad_employee", async () => {
    state.answers = [[]];
    await expect(setEmployeeName(owner, ID, "রহিম")).rejects.toThrow("bad_employee");
  });
});

describe("staff on and off", () => {
  it("an employee can't switch staff off", async () => {
    await expect(setEmployeeActive(staff, ID, false)).rejects.toThrow("forbidden");
    expect(state.queries).toEqual([]);
  });

  it("switching off marks the employee inactive and ends all their sessions", async () => {
    state.answers = [[{ role: "employee" }], [{ id: ID }], []];
    expect(await setEmployeeActive(owner, ID, false)).toEqual({ active: false });
    expect(state.queries[1]).toMatch(/update users set active = \? where id = \? and shop_id = \? returning id/);
    expect(state.queries[2]).toMatch(/delete from sessions where user_id = \? and shop_id = \?/);
  });

  it("switching back on keeps sessions alone", async () => {
    state.answers = [[{ role: "employee" }], [{ id: ID }]];
    expect(await setEmployeeActive(owner, ID, true)).toEqual({ active: true });
    expect(state.queries).toHaveLength(2);
  });

  it("the owner's own account or another shop's user is bad_employee", async () => {
    state.answers = [[]];
    await expect(setEmployeeActive(owner, ID, false)).rejects.toThrow("bad_employee");
  });
});

describe("admins (ADR-0022)", () => {
  const boss: SessionUser = { ...owner, owner: true };
  const admin: SessionUser = { ...owner, id: "a2", owner: false };

  it("an admin who isn't the owner can't change another admin", async () => {
    state.answers = [[{ role: "admin" }]];
    await expect(setEmployeeActive(admin, ID, false)).rejects.toThrow("forbidden");
    expect(state.queries).toHaveLength(1);
  });

  it("only the owner sets a role; anything but admin or employee is bad_role", async () => {
    await expect(setEmployeeRole(admin, ID, "admin")).rejects.toThrow("forbidden");
    await expect(setEmployeeRole(boss, ID, "boss")).rejects.toThrow("bad_role");
    expect(roleOf("employee")).toBe("employee");
    expect(state.queries).toEqual([]);
  });

  it("the owner makes an active staff member admin", async () => {
    state.answers = [[{ role: "employee" }], [{ id: ID }]];
    expect(await setEmployeeRole(boss, ID, "admin")).toEqual({ role: "admin" });
    expect(state.queries[1]).toMatch(/update users set role = \? where id = \? and shop_id = \? and active/);
  });
});
