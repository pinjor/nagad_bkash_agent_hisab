import "fake-indexeddb/auto";
import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { SettingsPage } from "@/features/settings/Settings";

// The testing-only সব ডাটা মুছুন (ADR-0024, BR-42).
const state = { settings: { digits: "bn" }, online: true, role: "admin", syncNow: vi.fn(async () => {}), shopName: "দোকান", userName: "মালিক" };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("@tanstack/react-router", () => ({ Link: ({ to, children }: { to: string; children: unknown }) => <a href={to}>{children as never}</a> }));

let me: Record<string, unknown> = {};
let resetReply: () => Response = () => Response.json({ ok: true, data_epoch: 1 });
type Call = { url: string; method: string; body: string };
function stub() {
  const calls: Call[] = [];
  vi.stubGlobal("fetch", vi.fn(async (url: string, init?: RequestInit) => {
    calls.push({ url, method: init?.method ?? "GET", body: String(init?.body ?? "") });
    if (url === "/api/me") return Response.json(me);
    if (url === "/api/reset") return resetReply();
    if (url === "/api/employees") return Response.json([]);
    return Response.json({});
  }));
  return calls;
}
const resets = (calls: Call[]) => calls.filter((call) => call.url === "/api/reset");

beforeEach(async () => {
  state.role = "admin"; state.online = true; state.syncNow.mockClear();
  me = { phone: "", pin: "", last_export_at: null, owner: true, reset_allowed: true };
  resetReply = () => Response.json({ ok: true, data_epoch: 1 });
  await db.transactions.clear();
  await db.session.put({ id: "main", token: "tok", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
  await db.settings.put({ id: "main", shop_name: "দোকান", owner_name: "মালিক", digits: "bn", configured: true, privacy_default: false, voice_on: false, updated_at: 1, failed_attempts: 0, blocked_until: 0 });
});
afterEach(() => { vi.unstubAllGlobals(); vi.restoreAllMocks(); });

async function openSheet() {
  render(<SettingsPage />);
  fireEvent.click(await screen.findByRole("button", { name: "সব ডাটা মুছুন" }));
  return screen.findByRole("dialog", { name: "সব ডাটা মুছুন" });
}
function fill(word: string, pin: string) {
  fireEvent.change(screen.getByLabelText("নিশ্চিত করতে লিখুন: রিসেট"), { target: { value: word } });
  fireEvent.change(screen.getByLabelText("পিন"), { target: { value: pin } });
  fireEvent.click(screen.getByRole("button", { name: "সব মুছে ফেলুন" }));
}

describe("সেটিংস → রিসেট (শুধু পরীক্ষার জন্য)", () => {
  it("shows the group only to the owner while the server allows it", async () => {
    stub();
    const { unmount } = render(<SettingsPage />);
    expect(await screen.findByRole("heading", { name: "রিসেট (শুধু পরীক্ষার জন্য)" })).toBeTruthy();
    unmount();
    me = { ...me, reset_allowed: false };
    render(<SettingsPage />);
    await screen.findByRole("heading", { name: "ভাষা" });
    await waitFor(() => expect(screen.queryByRole("button", { name: "সব ডাটা মুছুন" })).toBeNull());
  });

  it("asks for the word রিসেট before sending anything", async () => {
    const calls = stub();
    await openSheet();
    expect(screen.getByText("সব হিসাব, খাতা, তথ্য, ছবি আর শুরুর হিসাব মুছে যাবে। কর্মচারী আর দোকানের নাম থাকবে। এটা আর ফেরত আনা যাবে না।")).toBeTruthy();
    expect(screen.getByRole("button", { name: "আগে ব্যাকআপ নিন" })).toBeTruthy();
    fill("reset", "1234");
    expect((await screen.findByRole("alert")).textContent).toBe("রিসেট লিখুন");
    expect(resets(calls)).toEqual([]);
  });

  it("posts the word and PIN, wipes this device and says it is done", async () => {
    const calls = stub();
    await db.transactions.add({ id: crypto.randomUUID(), txn_type: "CASH_IN", amount_paisa: 100, date: "2026-12-28", created_at: 1, updated_at: 1, device_id: "phone", synced: false, version: 1, deleted: false, status: "active" });
    await openSheet();
    fill("রিসেট", "1234");
    expect((await screen.findByRole("status")).textContent).toBe("সব ডাটা মুছে ফেলা হয়েছে");
    expect(JSON.parse(resets(calls)[0]?.body ?? "{}")).toEqual({ pin: "1234", confirm: "রিসেট" });
    expect(await db.transactions.count()).toBe(0);
    expect((await db.settings.get("main"))?.configured).toBe(false);
    expect(state.syncNow).toHaveBeenCalled();
    expect(screen.queryByRole("dialog")).toBeNull();
  });

  it("says পিন মিলেনি for a wrong PIN and keeps the data", async () => {
    stub();
    resetReply = () => Response.json({ error: "bad_pin" }, { status: 400 });
    await db.transactions.add({ id: crypto.randomUUID(), txn_type: "CASH_IN", amount_paisa: 100, date: "2026-12-28", created_at: 1, updated_at: 1, device_id: "phone", synced: false, version: 1, deleted: false, status: "active" });
    await openSheet();
    fill("রিসেট", "9999");
    expect((await screen.findByRole("alert")).textContent).toBe("পিন মিলেনি");
    expect(await db.transactions.count()).toBe(1);
  });

  it("needs the internet", async () => {
    const calls = stub();
    await openSheet();
    state.online = false;
    fireEvent.click(screen.getByRole("button", { name: "বন্ধ করুন" }));
    fireEvent.click(screen.getByRole("button", { name: "সব ডাটা মুছুন" }));
    await screen.findByRole("dialog", { name: "সব ডাটা মুছুন" });
    fill("রিসেট", "1234");
    expect((await screen.findByRole("alert")).textContent).toBe("রিসেট করতে ইন্টারনেট লাগবে");
    expect(resets(calls)).toEqual([]);
  });

  it("says রিসেট হয়নি when the server refuses for another reason", async () => {
    stub();
    resetReply = () => Response.json({ error: "reset_off" }, { status: 403 });
    await openSheet();
    fill("রিসেট", "1234");
    expect((await screen.findByRole("alert")).textContent).toBe("রিসেট হয়নি");
  });
});
