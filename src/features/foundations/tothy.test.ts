import "fake-indexeddb/auto";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db, queueEntry, queuePhotos } from "@/features/foundations/db";
import { buildOutbox, countPendingPhotos, purgeAccepted, uploadPhotos } from "@/features/foundations/sync";

const info = { phone: "01722222222", name: "করিম", address: "ঢাকা", remarks: "" };

beforeEach(async () => {
  await Promise.all([db.transactions.clear(), db.txn_legs.clear(), db.txn_info.clear(), db.photos.clear()]);
  await db.session.put({ id: "main", token: "tok", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
});
afterEach(() => vi.unstubAllGlobals());

describe("তথ্য outbox", () => {
  it("queueEntry with info writes one txn_info row with the txn id", async () => {
    const id = await queueEntry("CASH_IN", "BKASH", 10000, { phone: "01722222222", info });
    const rows = await db.txn_info.toArray();
    expect(rows).toHaveLength(1);
    expect(rows[0]).toMatchObject({ txn_id: id, ...info, writer: "মালিক" });
    const out = await buildOutbox();
    expect(out.txn_info).toEqual([{ txn_id: id, ...info, created_at: rows[0]!.created_at }]);
  });

  it("queueEntry without info writes no txn_info row and the outbox has txn_info: []", async () => {
    await queueEntry("CASH_IN", "BKASH", 10000, { phone: "01722222222" });
    expect(await db.txn_info.count()).toBe(0);
    expect((await buildOutbox()).txn_info).toEqual([]);
  });

  it("purgeAccepted removes info rows whose transaction leaves the outbox (accepted or blocked)", async () => {
    const kept = await queueEntry("CASH_OUT", "CASH", 500, { phone: "01722222222", info });
    const accepted = await queueEntry("CASH_IN", "BKASH", 100, { phone: "01722222222", info });
    const blocked = await queueEntry("FLEXI", "FLEXI", 100, { phone: "01722222222", info });
    await purgeAccepted({ transactions: [accepted, blocked], legs: [], people: [], loans: [], loan_events: [] });
    expect((await db.txn_info.toArray()).map((r) => r.txn_id)).toEqual([kept]);
  });
});

describe("তথ্য photos", () => {
  const png = () => new Blob([new Uint8Array([1, 2, 3])], { type: "image/png" });

  it("queuePhotos stores each photo with its kind and phone", async () => {
    await queuePhotos("01722222222", [{ kind: "nid", blob: png() }, { kind: "photo", blob: png() }]);
    const rows = (await db.photos.toArray()).sort((a, b) => a.created_at - b.created_at);
    expect(rows.map((r) => [r.phone, r.kind, r.content_type])).toEqual([["01722222222", "nid", "image/png"], ["01722222222", "photo", "image/png"]]);
    expect(await countPendingPhotos()).toBe(2);
  });

  it("uploadPhotos: 200 deletes, 400 drops, a 500 or a network error keeps", async () => {
    await queuePhotos("01722222222", [{ kind: "nid", blob: png() }, { kind: "photo", blob: png() }, { kind: "birth", blob: png() }, { kind: "other", blob: png() }]);
    const ids = (await db.photos.toArray()).sort((a, b) => a.created_at - b.created_at).map((r) => r.id);
    const calls: { url: string; init: RequestInit }[] = [];
    const answers = [200, 400, 500];
    vi.stubGlobal("fetch", vi.fn(async (url: string, init: RequestInit) => {
      calls.push({ url, init });
      const status = answers.shift();
      if (status === undefined) throw new TypeError("Failed to fetch");
      return new Response(JSON.stringify(status === 200 ? { ok: true } : { error: "x" }), { status });
    }));
    expect(await uploadPhotos()).toEqual({ sent: 1, dropped: 1, kept: 2 });
    expect((await db.photos.toArray()).map((r) => r.id).sort()).toEqual([ids[2], ids[3]].sort());
    expect(calls[0]!.url).toBe(`/api/photos/${ids[0]}?phone=01722222222&kind=nid`);
    expect(calls[0]!.init.method).toBe("PUT");
    const headers = new Headers(calls[0]!.init.headers);
    expect(headers.get("content-type")).toBe("image/png");
    expect(headers.get("authorization")).toBe("Bearer tok");
  });

  it("a photo the server refused (not 400) waits 1, 2, 4 min before the next try; others still go", async () => {
    vi.useFakeTimers({ toFake: ["Date"] });
    const t0 = new Date("2026-12-25T05:00:00Z").getTime();
    vi.setSystemTime(t0);
    try {
      await queuePhotos("01722222222", [{ kind: "nid", blob: png() }, { kind: "photo", blob: png() }]);
      const [big, ok] = (await db.photos.toArray()).sort((a, b) => a.created_at - b.created_at).map((r) => r.id);
      let bigStatus = 413;
      const calls: string[] = [];
      vi.stubGlobal("fetch", vi.fn(async (url: string) => {
        const id = url.split("/api/photos/")[1]!.split("?")[0]!;
        calls.push(id);
        const status = id === big ? bigStatus : 200;
        return new Response(JSON.stringify(status === 200 ? { ok: true } : { error: "x" }), { status });
      }));
      const tries = () => calls.filter((id) => id === big).length;
      const at = async (ms: number) => { vi.setSystemTime(t0 + ms); return uploadPhotos(); };

      expect(await at(0)).toEqual({ sent: 1, dropped: 0, kept: 1 });
      expect(calls).toContain(ok);
      expect(tries()).toBe(1);
      expect(await at(59_000)).toEqual({ sent: 0, dropped: 0, kept: 1 });
      expect(tries()).toBe(1);
      await at(60_000);
      expect(tries()).toBe(2);
      await at(60_000 + 119_000);
      expect(tries()).toBe(2);
      await at(60_000 + 120_000);
      expect(tries()).toBe(3);
      bigStatus = 200;
      await at(180_000 + 239_000);
      expect(tries()).toBe(3);
      expect(await at(180_000 + 240_000)).toEqual({ sent: 1, dropped: 0, kept: 0 });
      expect(await db.photos.count()).toBe(0);
    } finally {
      vi.useRealTimers();
    }
  });
});
