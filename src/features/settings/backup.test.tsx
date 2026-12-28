import "fake-indexeddb/auto";
import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { backupDue, backupNote, backupWindow } from "@/features/foundations/backup";
import { BackupReminder } from "@/features/home/BackupReminder";
import { SettingsPage } from "@/features/settings/Settings";

// The owner's backup file (ADR-0020).
const state = { settings: { digits: "bn" }, online: true, role: "admin", syncNow: vi.fn(async () => {}), shopName: "দোকান", userName: "মালিক" };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("@tanstack/react-router", () => ({ Link: ({ to, children }: { to: string; children: unknown }) => <a href={to}>{children as never}</a> }));

const day = 86_400_000;
let last: string | null = null;
type Call = { url: string; method: string; auth: string | null };

function stub(exportReply: () => Response = () => new Response(new Blob(["PK"]), { headers: { "content-disposition": 'attachment; filename="hisab-backup-2026-12-27.xlsx"' } })) {
  const calls: Call[] = [];
  vi.stubGlobal("fetch", vi.fn(async (url: string, init?: RequestInit) => {
    const method = init?.method ?? "GET";
    calls.push({ url, method, auth: new Headers(init?.headers).get("authorization") });
    if (url === "/api/me") return Response.json({ phone: "", pin: "", last_export_at: last });
    if (url.startsWith("/api/export")) return exportReply();
    if (url === "/api/employees") return Response.json([]);
    return Response.json({});
  }));
  return calls;
}
const exports = (calls: Call[]) => calls.filter((c) => c.url.startsWith("/api/export"));
const dhakaToday = () => new Date().toLocaleDateString("en-CA", { timeZone: "Asia/Dhaka" });
let clicked: string[] = [];

beforeEach(async () => {
  state.role = "admin"; state.online = true; state.syncNow.mockClear(); last = null; clicked = [];
  await db.transactions.clear();
  await db.session.put({ id: "main", token: "tok", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
  vi.stubGlobal("URL", Object.assign(URL, { createObjectURL: vi.fn(() => "blob:x"), revokeObjectURL: vi.fn() }));
  vi.spyOn(HTMLAnchorElement.prototype, "click").mockImplementation(function (this: HTMLAnchorElement) { clicked.push(this.download); });
});
afterEach(() => { vi.unstubAllGlobals(); vi.restoreAllMocks(); });

describe("backup rules", () => {
  it("is due when never taken or older than 7 days", () => {
    const now = new Date("2026-12-27T06:00:00Z");
    expect(backupDue(null, now)).toBe("never");
    expect(backupDue(new Date(now.getTime() - 8 * day).toISOString(), now)).toBe("old");
    expect(backupDue(new Date(now.getTime() - 2 * day).toISOString(), now)).toBeNull();
    expect(backupNote(null)).toBe("এখনো ব্যাকআপ নেওয়া হয়নি");
    expect(backupNote("2026-12-27T04:30:00.000Z")).toMatch(/^শেষ ব্যাকআপ: /);
  });
});

describe("সেটিংস → ভাষা", () => {
  it("labels the বাংলা/English switch ভাষা", async () => {
    stub();
    render(<SettingsPage />);
    expect(await screen.findByRole("heading", { name: "ভাষা" })).toBeTruthy();
    expect(screen.queryByRole("heading", { name: "সংখ্যা" })).toBeNull();
  });
});

describe("সেটিংস → ডাটা ব্যাকআপ", () => {
  it("downloads the file after a sync and shows when", async () => {
    const calls = stub();
    render(<SettingsPage />);
    expect(await screen.findByText("এখনো ব্যাকআপ নেওয়া হয়নি")).toBeTruthy();
    fireEvent.click(screen.getByRole("button", { name: "ডাউনলোড করুন" }));
    expect(await screen.findByText("ব্যাকআপ ফাইল তৈরি হয়েছে")).toBeTruthy();
    expect(state.syncNow).toHaveBeenCalled();
    expect(exports(calls)).toEqual([{ url: "/api/export", method: "GET", auth: "Bearer tok" }]);
    expect(clicked).toEqual(["hisab-backup-2026-12-27.xlsx"]);
    expect(screen.getByText(/^শেষ ব্যাকআপ: /)).toBeTruthy();
  });

  it("rows still on this device: says they are missing, still downloads", async () => {
    stub();
    await db.transactions.add({ id: crypto.randomUUID(), txn_type: "CASH_IN", amount_paisa: 100, date: "2026-12-27", created_at: 1, updated_at: 1, device_id: "d", synced: false, version: 1, deleted: false, status: "active" } as never);
    render(<SettingsPage />);
    fireEvent.click(await screen.findByRole("button", { name: "ডাউনলোড করুন" }));
    expect(await screen.findByText("এই ফোনের কিছু হিসাব এখনো পাঠানো হয়নি, সেগুলো এই ফাইলে নেই")).toBeTruthy();
    expect(clicked).toHaveLength(1);
  });

  it("offline asks for internet; a server error says it failed", async () => {
    const calls = stub(() => Response.json({ error: "server" }, { status: 500 }));
    state.online = false;
    const { unmount } = render(<SettingsPage />);
    fireEvent.click(screen.getByRole("button", { name: "ডাউনলোড করুন" }));
    expect(await screen.findByText("ব্যাকআপ নিতে ইন্টারনেট লাগবে")).toBeTruthy();
    expect(exports(calls)).toEqual([]);
    unmount();
    state.online = true;
    render(<SettingsPage />);
    fireEvent.click(screen.getByRole("button", { name: "ডাউনলোড করুন" }));
    expect(await screen.findByText("ব্যাকআপ নেওয়া যায়নি")).toBeTruthy();
    expect(clicked).toEqual([]);
  });

  it("staff see no backup row", () => {
    stub();
    state.role = "employee";
    render(<SettingsPage />);
    expect(screen.queryByText("ডাটা ব্যাকআপ")).toBeNull();
  });
});

describe("a chosen period (ADR-0023)", () => {
  it("turns each choice into Dhaka days", () => {
    expect(backupWindow("all", "2026-12-28")).toBeNull();
    expect(backupWindow("7", "2026-12-28")).toEqual({ from: "2026-12-22", to: "2026-12-28" });
    expect(backupWindow("30", "2026-12-28")).toEqual({ from: "2026-11-29", to: "2026-12-28" });
    expect(backupWindow("pick", "2026-12-28", { from: "2026-12-01", to: "2026-12-05" })).toEqual({ from: "2026-12-01", to: "2026-12-05" });
    expect(backupWindow("pick", "2026-12-28", { from: "2026-12-06", to: "2026-12-05" })).toBe("bad");
    expect(backupWindow("pick", "2026-12-28", { from: "", to: "2026-12-05" })).toBe("bad");
  });

  it("৭ দিন downloads that week and leaves শেষ ব্যাকআপ alone", async () => {
    const calls = stub();
    render(<SettingsPage />);
    expect(await screen.findByText("এখনো ব্যাকআপ নেওয়া হয়নি")).toBeTruthy();
    expect(screen.getByRole("button", { name: "সব সময়" }).getAttribute("aria-pressed")).toBe("true");
    fireEvent.click(screen.getByRole("button", { name: "৭ দিন" }));
    fireEvent.click(screen.getByRole("button", { name: "ডাউনলোড করুন" }));
    expect(await screen.findByText("ব্যাকআপ ফাইল তৈরি হয়েছে")).toBeTruthy();
    const today = dhakaToday();
    const week = backupWindow("7", today) as { from: string; to: string };
    expect(exports(calls).map((c) => c.url)).toEqual([`/api/export?from=${week.from}&to=${week.to}`]);
    expect(screen.getByText("এখনো ব্যাকআপ নেওয়া হয়নি")).toBeTruthy();
  });

  it("তারিখ বাছুন refuses a start after the end and downloads nothing", async () => {
    const calls = stub();
    render(<SettingsPage />);
    fireEvent.click(await screen.findByRole("button", { name: "তারিখ বাছুন" }));
    fireEvent.change(screen.getByLabelText("শুরু"), { target: { value: "2026-12-10" } });
    fireEvent.change(screen.getByLabelText("শেষ"), { target: { value: "2026-12-05" } });
    fireEvent.click(screen.getByRole("button", { name: "ডাউনলোড করুন" }));
    expect(await screen.findByText("শুরুর তারিখ শেষের তারিখের পরে হতে পারে না")).toBeTruthy();
    expect(exports(calls)).toEqual([]);
    fireEvent.change(screen.getByLabelText("শেষ"), { target: { value: "2026-12-12" } });
    fireEvent.click(screen.getByRole("button", { name: "ডাউনলোড করুন" }));
    expect(await screen.findByText("ব্যাকআপ ফাইল তৈরি হয়েছে")).toBeTruthy();
    expect(exports(calls).map((c) => c.url)).toEqual(["/api/export?from=2026-12-10&to=2026-12-12"]);
  });
});

describe("home reminder", () => {
  it("shows for never and for 8 days, links to সেটিংস", async () => {
    stub();
    const { unmount } = render(<BackupReminder />);
    expect(await screen.findByText("এখনো ডাটা ব্যাকআপ নেওয়া হয়নি")).toBeTruthy();
    expect(screen.getByRole("link", { name: "ব্যাকআপ নিন" }).getAttribute("href")).toBe("/settings");
    unmount();
    last = new Date(Date.now() - 8 * day).toISOString();
    render(<BackupReminder />);
    expect(await screen.findByText("৭ দিনের বেশি ডাটা ব্যাকআপ নেওয়া হয়নি")).toBeTruthy();
  });

  it("stays away after a recent backup, offline, and for staff", async () => {
    const calls = stub();
    last = new Date(Date.now() - 2 * day).toISOString();
    const a = render(<BackupReminder />);
    await waitFor(() => expect(calls.some((c) => c.url === "/api/me")).toBe(true));
    expect(screen.queryByText(/ডাটা ব্যাকআপ নেওয়া হয়নি/)).toBeNull();
    a.unmount();
    state.role = "employee";
    const before = calls.length;
    render(<BackupReminder />);
    expect(screen.queryByText(/ব্যাকআপ/)).toBeNull();
    expect(calls.length).toBe(before);
  });
});
