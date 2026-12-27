// @vitest-environment node
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { db, type Sql } from "../db";
import { itDatabase, seedShop } from "./harness";

const url = await itDatabase("schema");
const schema = readFileSync(resolve(process.cwd(), "server/sql/001_init.sql"), "utf8");

describe.skipIf(!url)("schema for owner edit and বাতিল (ADR-0017)", () => {
  let sql: Sql;
  beforeAll(async () => { sql = await db(); });
  afterAll(async () => { await sql?.end({ timeout: 1 }); });

  it("re-applies cleanly and has the new columns and audit table", async () => {
    await sql.unsafe(schema);
    await sql.unsafe(schema);
    const columns = await sql<{ table_name: string; column_name: string }[]>`
      select table_name, column_name from information_schema.columns where table_schema = 'public'`;
    const has = (table: string, column: string) => columns.some((c) => c.table_name === table && c.column_name === column);
    for (const column of ["loan_id", "loan_event_id", "voided_by", "edited_at", "edited_by"]) expect(has("transactions", column), column).toBe(true);
    for (const column of ["voided_at", "voided_by", "void_reason", "edited_at", "edited_by"]) expect(has("loans", column), column).toBe(true);
    for (const column of ["voided_at", "voided_by"]) expect(has("loan_events", column), column).toBe(true);
    for (const column of ["deleted_at", "deleted_by", "edited_at", "edited_by"]) expect(has("people", column), column).toBe(true);
    for (const column of ["edited_at", "edited_by"]) expect(has("txn_info", column), column).toBe(true);
    for (const column of ["id", "shop_id", "entity", "entity_id", "action", "before", "after", "actor_id", "at"]) expect(has("ledger_edits", column), column).toBe(true);
  });

  it("links exact loan and repayment pairs to their money entries, and leaves ambiguous ones alone", async () => {
    const { shop_id, owner } = await seedShop(sql, "s1");
    const person = crypto.randomUUID();
    await sql`insert into people (id, shop_id, name, created_at) values (${person}, ${shop_id}, 'করিম', now())`;
    const at = new Date("2026-12-20T05:00:00.123Z");
    const loan = crypto.randomUUID();
    const lend = crypto.randomUUID();
    const event = crypto.randomUUID();
    const repay = crypto.randomUUID();
    const at2 = new Date("2026-12-21T05:00:00.456Z");
    await sql`insert into loans (id, shop_id, person_id, direction, principal_paisa, pocket_id, opened_at, status, created_by) values (${loan}, ${shop_id}, ${person}, 'lend', 50000, 'CASH', ${at}, 'partial', ${owner.id})`;
    await sql`insert into transactions (id, shop_id, txn_type, amount_paisa, date, status, device_id, created_by, created_at) values (${lend}, ${shop_id}, 'LEND', 50000, '2026-12-20', 'active', 'd', ${owner.id}, ${at})`;
    await sql`insert into loan_events (id, shop_id, loan_id, type, amount_paisa, at) values (${event}, ${shop_id}, ${loan}, 'repayment', 10000, ${at2})`;
    await sql`insert into transactions (id, shop_id, txn_type, amount_paisa, date, status, device_id, created_by, created_at) values (${repay}, ${shop_id}, 'REPAY_IN', 10000, '2026-12-21', 'active', 'd', ${owner.id}, ${at2})`;
    // Two identical loans at one instant and one LEND: nothing to choose between, so no link.
    const twinAt = new Date("2026-12-22T05:00:00.789Z");
    const twins = [crypto.randomUUID(), crypto.randomUUID()];
    for (const id of twins) await sql`insert into loans (id, shop_id, person_id, direction, principal_paisa, pocket_id, opened_at, status) values (${id}, ${shop_id}, ${person}, 'lend', 7000, 'CASH', ${twinAt}, 'open')`;
    const twinLend = crypto.randomUUID();
    await sql`insert into transactions (id, shop_id, txn_type, amount_paisa, date, status, device_id, created_at) values (${twinLend}, ${shop_id}, 'LEND', 7000, '2026-12-22', 'active', 'd', ${twinAt})`;

    await sql.unsafe(schema);

    const linked = await sql<{ id: string; loan_id: string | null; loan_event_id: string | null }[]>`select id, loan_id, loan_event_id from transactions where shop_id = ${shop_id}`;
    const row = (id: string) => linked.find((r) => r.id === id);
    expect(row(lend)?.loan_id).toBe(loan);
    expect(row(repay)?.loan_event_id).toBe(event);
    expect(row(twinLend)?.loan_id).toBeNull();
  });
});
