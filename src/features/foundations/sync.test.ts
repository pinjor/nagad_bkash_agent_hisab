import "fake-indexeddb/auto";
import { afterEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { epochChanged, purgeAccepted, refreshRole, syncPending, wipeLocal } from "@/features/foundations/sync";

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

describe("test reset (ADR-0024)", () => {
  afterEach(() => vi.unstubAllGlobals());
  const session = { id: "main" as const, token: "tok", role: "admin" as const, user_id: "u1", shop_id: "s1", name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" };
  const cache = { pockets: { CASH: 500 }, today: { sale_paisa: 0, cash_out_paisa: 0, lend_paisa: 0, borrow_paisa: 0, txn_count: 0 }, lend_open: 0, borrow_open: 0, lend_count: 0, borrow_count: 0, configured: true, people: [], loans: [], data_epoch: 2 };
  async function seed() {
    for (const table of [db.transactions, db.txn_legs, db.people, db.loans, db.loan_events, db.txn_info, db.photos]) await table.clear();
    await db.session.put(session);
    await db.settings.put({ id: "main", shop_name: "দোকান", owner_name: "মালিক", digits: "bn", configured: true, privacy_default: false, voice_on: false, updated_at: 1, failed_attempts: 0, blocked_until: 0, cache });
    const txn = crypto.randomUUID();
    await db.transactions.add({ id: txn, txn_type: "CASH_IN", amount_paisa: 100, date: "2026-12-28", created_at: 1, updated_at: 1, device_id: "phone", synced: false, version: 1, deleted: false, status: "active" });
    await db.txn_legs.add({ id: crypto.randomUUID(), txn_id: txn, pocket_id: "CASH", amount_paisa: 100 });
    await db.txn_info.add({ txn_id: txn, phone: "01722222222", name: "রহিম", address: "", remarks: "", created_at: 1 });
    await db.people.add({ id: crypto.randomUUID(), name: "করিম", phone: "", created_at: 1 });
    await db.photos.add({ id: crypto.randomUUID(), phone: "01722222222", kind: "nid", content_type: "image/png", bytes: new ArrayBuffer(1), created_at: 1 });
    return txn;
  }
  const wiped = async () => {
    for (const table of [db.transactions, db.txn_legs, db.people, db.loans, db.loan_events, db.txn_info, db.photos]) expect(await table.count(), table.name).toBe(0);
    const settings = await db.settings.get("main");
    expect(settings?.cache).toBeUndefined();
    expect(settings?.configured).toBe(false);
    expect((await db.session.get("main"))?.token).toBe("tok");
  };

  it("sends the cached data_epoch with /api/sync", async () => {
    await seed();
    const bodies: Record<string, unknown>[] = [];
    vi.stubGlobal("fetch", vi.fn(async (url: string, init?: RequestInit) => {
      if (url === "/api/sync") bodies.push(JSON.parse(String(init?.body)));
      return Response.json({ accepted: { transactions: [], legs: [], people: [], loans: [], loan_events: [], txn_info: [] }, rejected: [] });
    }));
    await syncPending();
    expect(bodies[0]?.["data_epoch"]).toBe(2);
  });

  it("wipes the outbox, photos and cache when the server answers 409 data_reset", async () => {
    await seed();
    const urls: string[] = [];
    vi.stubGlobal("fetch", vi.fn(async (url: string) => { urls.push(url); return Response.json({ error: "data_reset" }, { status: 409 }); }));
    const result = await syncPending();
    expect(result.pending).toBe(0);
    await wiped();
    expect(urls.some((url) => url.startsWith("/api/photos/"))).toBe(false);
  });

  it("checks the epoch before uploading photos when only photos wait", async () => {
    await seed();
    for (const table of [db.transactions, db.txn_legs, db.people, db.txn_info]) await table.clear();
    const urls: string[] = [];
    vi.stubGlobal("fetch", vi.fn(async (url: string) => { urls.push(url); return Response.json({ error: "data_reset" }, { status: 409 }); }));
    await syncPending();
    expect(urls).toEqual(["/api/sync"]);
    expect(await db.photos.count()).toBe(0);
  });

  it("drops rows the server refused as data_reset", async () => {
    const txn = await seed();
    const legs = (await db.txn_legs.toArray()).map((leg) => leg.id);
    const people = (await db.people.toArray()).map((person) => person.id);
    vi.stubGlobal("fetch", vi.fn(async (url: string) => url === "/api/sync"
      ? Response.json({ accepted: { transactions: [], legs: [], people: [], loans: [], loan_events: [], txn_info: [] }, rejected: [{ id: txn, reason: "data_reset" }, ...legs.map((id) => ({ id, reason: "data_reset" })), { id: txn, reason: "data_reset" }, ...people.map((id) => ({ id, reason: "data_reset" }))] })
      : new Response(null, { status: 200 })));
    const result = await syncPending();
    expect(result.pending).toBe(0);
    expect(await db.txn_legs.count()).toBe(0);
    expect(await db.txn_info.count()).toBe(0);
  });

  it("wipeLocal keeps the session and the settings row", async () => {
    await seed();
    await wipeLocal();
    await wiped();
    expect((await db.settings.get("main"))?.shop_name).toBe("দোকান");
  });

  it("epochChanged is true only when both are known and the server's is higher", () => {
    expect(epochChanged(1, 2)).toBe(true);
    expect(epochChanged(2, 2)).toBe(false);
    expect(epochChanged(3, 2)).toBe(false);
    expect(epochChanged(undefined, 2)).toBe(false);
    expect(epochChanged(1, undefined)).toBe(false);
  });
});
