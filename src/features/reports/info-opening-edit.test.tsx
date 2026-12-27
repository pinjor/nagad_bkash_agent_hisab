import "fake-indexeddb/auto";
import { fireEvent, render, screen, waitFor, within } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { TothyDetail } from "@/features/reports/TothyDetail";
import { SettingsPage } from "@/features/settings/Settings";
import type { InfoRecord } from "@/features/reports/tothy-list";

// তথ্য and শুরুর হিসাব owner edit (ADR-0019).
const state = { settings: { digits: "bn" }, online: true, role: "admin", syncNow: vi.fn(async () => {}), shopName: "দোকান", userName: "মালিক" };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("@tanstack/react-router", () => ({ Link: ({ children }: { children: unknown }) => children }));

const T = "88888888-8888-4888-8888-888888888888";
const O = "99999999-9999-4999-8999-999999999999";
type Call = { url: string; method: string; body: unknown };

function stub(overrides: Record<string, () => Response> = {}) {
  const calls: Call[] = [];
  vi.stubGlobal("fetch", vi.fn(async (url: string, init?: RequestInit) => {
    const method = init?.method ?? "GET";
    calls.push({ url, method, body: init?.body ? JSON.parse(String(init.body)) : undefined });
    const key = `${method} ${url}`;
    if (overrides[key]) return overrides[key]!();
    if (key === "GET /api/opening") return Response.json({ id: O, pockets: { CASH: 100000, BKASH: 50000 } });
    if (key === "GET /api/employees") return Response.json([]);
    if (method === "POST") return Response.json({ ok: true });
    return Response.json({ found: false });
  }));
  return calls;
}
const posts = (calls: Call[]) => calls.filter((c) => c.method === "POST" && c.url !== "/api/sync");
const record = (over: Partial<InfoRecord> = {}): InfoRecord => ({
  txn_id: T, date: "2026-12-27", created_at: Date.now(), txn_type: "CASH_IN", amount_paisa: 50000, pocket_id: "BKASH", status: "active",
  phone: "01722222222", name: "রহিম", address: "", remarks: "", writer: "লিটন", photo_count: 0, ...over,
});

beforeEach(async () => {
  state.role = "admin"; state.online = true; state.syncNow.mockClear();
  await db.transactions.clear();
  await db.session.put({ id: "main", token: "tok", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
});
afterEach(() => vi.unstubAllGlobals());

describe("তথ্য এডিট", () => {
  it("saves name, address and remarks and shows them", async () => {
    const calls = stub();
    render(<TothyDetail record={record()} onClose={() => {}} />);
    fireEvent.click(screen.getByRole("button", { name: "তথ্য এডিট" }));
    const sheet = screen.getByRole("dialog", { name: "তথ্য এডিট" });
    fireEvent.change(within(sheet).getByLabelText("নাম"), { target: { value: "রহিম উদ্দিন" } });
    fireEvent.change(within(sheet).getByLabelText("ঠিকানা"), { target: { value: "বাজার রোড" } });
    fireEvent.change(within(sheet).getByLabelText("মন্তব্য"), { target: { value: "নিয়মিত" } });
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    await screen.findByText("বদলানো হয়েছে");
    expect(posts(calls)).toEqual([{ url: `/api/info/${T}/edit`, method: "POST", body: { name: "রহিম উদ্দিন", address: "বাজার রোড", remarks: "নিয়মিত" } }]);
    expect(screen.getByRole("heading", { name: "রহিম উদ্দিন" })).toBeTruthy();
    expect(screen.getByText("বাজার রোড")).toBeTruthy();
    expect(screen.queryByRole("dialog", { name: "তথ্য এডিট" })).toBeNull();
  });

  it("needs a name, and refuses offline without sending", async () => {
    const calls = stub();
    render(<TothyDetail record={record()} onClose={() => {}} />);
    fireEvent.click(screen.getByRole("button", { name: "তথ্য এডিট" }));
    const sheet = screen.getByRole("dialog", { name: "তথ্য এডিট" });
    fireEvent.change(within(sheet).getByLabelText("নাম"), { target: { value: "  " } });
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    expect(await within(sheet).findByText("নাম দিন")).toBeTruthy();
    state.online = false;
    fireEvent.change(within(sheet).getByLabelText("নাম"), { target: { value: "করিম" } });
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    expect(await within(sheet).findByText("বদলাতে ইন্টারনেট লাগবে")).toBeTruthy();
    expect(posts(calls)).toEqual([]);
  });

  it("no এডিট for staff, a বাতিল record or a pending one", () => {
    stub();
    state.role = "employee";
    const { unmount } = render(<TothyDetail record={record()} onClose={() => {}} />);
    expect(screen.queryByRole("button", { name: "তথ্য এডিট" })).toBeNull();
    unmount();
    state.role = "admin";
    const again = render(<TothyDetail record={record({ status: "void" })} onClose={() => {}} />);
    expect(screen.queryByRole("button", { name: "তথ্য এডিট" })).toBeNull();
    again.unmount();
    render(<TothyDetail record={record({ pending: true })} onClose={() => {}} />);
    expect(screen.queryByRole("button", { name: "তথ্য এডিট" })).toBeNull();
  });
});

describe("শুরুর হিসাব এডিট", () => {
  it("loads each pocket and sends only what changed", async () => {
    const calls = stub();
    render(<SettingsPage />);
    fireEvent.click(screen.getByRole("button", { name: "শুরুর হিসাব এডিট" }));
    const sheet = await screen.findByRole("dialog", { name: "শুরুর হিসাব এডিট" });
    const bkash = await within(sheet).findByLabelText("বিকাশ");
    await waitFor(() => expect((bkash as HTMLInputElement).value).toBe("500"));
    expect((within(sheet).getByLabelText("হাতে নগদ") as HTMLInputElement).value).toBe("1000");
    expect((within(sheet).getByLabelText("রকেট") as HTMLInputElement).value).toBe("0");
    fireEvent.change(bkash, { target: { value: "800" } });
    fireEvent.change(within(sheet).getByLabelText("রকেট"), { target: { value: "200" } });
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    await screen.findByText("বদলানো হয়েছে");
    expect(posts(calls)).toEqual([{ url: "/api/opening/edit", method: "POST", body: { pockets: { BKASH: 80000, ROCKET: 20000 } } }]);
    expect(state.syncNow).toHaveBeenCalled();
  });

  it("a refused edit says why", async () => {
    stub({ "POST /api/opening/edit": () => Response.json({ error: "over_balance" }, { status: 409 }) });
    render(<SettingsPage />);
    fireEvent.click(screen.getByRole("button", { name: "শুরুর হিসাব এডিট" }));
    const sheet = await screen.findByRole("dialog", { name: "শুরুর হিসাব এডিট" });
    const cash = await within(sheet).findByLabelText("হাতে নগদ");
    await waitFor(() => expect((cash as HTMLInputElement).value).toBe("1000"));
    fireEvent.change(cash, { target: { value: "10" } });
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    expect(await within(sheet).findByText("মোট ব্যালেন্স শূন্যের নিচে যাবে")).toBeTruthy();
  });

  it("with no opening yet it says so; staff don't see it", async () => {
    stub({ "GET /api/opening": () => Response.json({ id: null, pockets: {} }) });
    const { unmount } = render(<SettingsPage />);
    fireEvent.click(screen.getByRole("button", { name: "শুরুর হিসাব এডিট" }));
    const sheet = await screen.findByRole("dialog", { name: "শুরুর হিসাব এডিট" });
    expect(await within(sheet).findByText("শুরুর হিসাব এখনো দেওয়া হয়নি")).toBeTruthy();
    expect(within(sheet).queryByRole("button", { name: "সেভ করুন" })).toBeNull();
    unmount();
    state.role = "employee";
    render(<SettingsPage />);
    expect(screen.queryByRole("button", { name: "শুরুর হিসাব এডিট" })).toBeNull();
  });
});
