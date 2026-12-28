import "fake-indexeddb/auto";
import { afterEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { purgeAccepted, refreshRole } from "@/features/foundations/sync";

describe("outbox purge", () => {
  it("deletes rows the server accepted and leaves the session", async () => {
    const txn = crypto.randomUUID();
    const leg = crypto.randomUUID();
    await db.transactions.add({ id: txn, txn_type: "CASH_IN", amount_paisa: 100, date: "2026-11-17", created_at: 1, updated_at: 1, device_id: "phone", synced: false, version: 1, deleted: false, status: "active" });
    await db.txn_legs.add({ id: leg, txn_id: txn, pocket_id: "CASH", amount_paisa: 100 });
    await db.session.put({ id: "main", token: "keep", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
    await purgeAccepted({ transactions: [txn], legs: [leg], people: [], loans: [], loan_events: [] });
    expect(await db.transactions.count()).toBe(0);
    expect(await db.txn_legs.count()).toBe(0);
    expect((await db.session.get("main"))?.token).toBe("keep");
  });
});

describe("role refresh (ADR-0022)", () => {
  afterEach(() => vi.unstubAllGlobals());
  const session = { id: "main", token: "tok", role: "employee" as const, user_id: "u1", shop_id: "s1", name: "রহিম", shop_name: "দোকান", pending: false, device_id: "phone" };

  it("saves the role /api/me returns when it changed", async () => {
    await db.session.put(session);
    vi.stubGlobal("fetch", vi.fn(async () => Response.json({ role: "admin", owner: false })));
    await refreshRole();
    expect((await db.session.get("main"))?.role).toBe("admin");
  });

  it("keeps the saved role when /api/me fails", async () => {
    await db.session.put(session);
    vi.stubGlobal("fetch", vi.fn(async () => { throw new TypeError("offline"); }));
    await refreshRole();
    expect((await db.session.get("main"))?.role).toBe("employee");
  });
});
