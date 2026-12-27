import "fake-indexeddb/auto";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { ApiError } from "@/features/foundations/sync";
import { ownerError, ownerReady } from "@/features/foundations/owner-edit";

const waiting = () => db.transactions.add({ id: crypto.randomUUID(), txn_type: "CASH_IN", amount_paisa: 100, date: "2026-12-27", created_at: 1, updated_at: 1, device_id: "d", synced: false, version: 1, deleted: false, status: "active" });

describe("ownerReady (ADR-0017)", () => {
  beforeEach(async () => { await Promise.all([db.transactions.clear(), db.people.clear(), db.loans.clear(), db.loan_events.clear()]); });

  it("refuses offline without syncing", async () => {
    const syncNow = vi.fn(async () => undefined);
    expect(await ownerReady({ online: false, syncNow })).toBe("বদলাতে ইন্টারনেট লাগবে");
    expect(syncNow).not.toHaveBeenCalled();
  });

  it("syncs first, then refuses while this device still has rows waiting", async () => {
    await waiting();
    const syncNow = vi.fn(async () => undefined);
    expect(await ownerReady({ online: true, syncNow })).toBe("আগে এই ফোনের হিসাব পাঠানো হোক, তারপর আবার চেষ্টা করুন");
    expect(syncNow).toHaveBeenCalledOnce();
  });

  it("is ready when the sync emptied the outbox", async () => {
    await waiting();
    const syncNow = vi.fn(async () => { await db.transactions.clear(); });
    expect(await ownerReady({ online: true, syncNow })).toBe("");
  });
});

describe("ownerError", () => {
  it("maps the server's codes to the spec's copy", () => {
    expect(ownerError(new ApiError(409, "over_balance"))).toBe("মোট ব্যালেন্স শূন্যের নিচে যাবে");
    expect(ownerError(new ApiError(409, "already_void"))).toBe("আগেই বাতিল হয়েছে");
    expect(ownerError(new ApiError(409, "unlinked"))).toBe("এই ধারের টাকার হিসাব মেলেনি, বদলানো যাবে না");
    expect(ownerError(new ApiError(400, "bad_amount"))).toBe("সঠিক টাকা লিখুন");
    expect(ownerError(new ApiError(400, "bad_phone"))).toBe("ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে");
    expect(ownerError(new ApiError(409, "not_editable"))).toBe("বদলানো যায়নি");
    expect(ownerError(new ApiError(500, "server"))).toBe("বদলানো যায়নি");
  });

  it("names what was repaid when the loan would go below it", () => {
    expect(ownerError(new ApiError(409, "below_repaid"), "৳২,০০০")).toBe("ফেরত হয়েছে ৳২,০০০, এর কম করা যাবে না");
  });

  it("treats a failed fetch as no internet", () => {
    expect(ownerError(new TypeError("Failed to fetch"))).toBe("বদলাতে ইন্টারনেট লাগবে");
  });
});
