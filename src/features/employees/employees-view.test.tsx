import "fake-indexeddb/auto";
import { fireEvent, render, screen } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { EmployeesPage } from "@/features/employees/Employees";

const state = { settings: { digits: "bn" }, online: true, role: "admin", syncNow: async () => {} };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Shell", () => ({ usePageTitle: () => {}, usePageBack: () => {} }));

const base = { created_at: "2026-12-01T04:00:00Z", txn_count: 0, cash_in_paisa: 0, cash_out_paisa: 0, flexi_paisa: 0, lend_count: 0, borrow_count: 0, person_count: 0, last_at: null, activity: [] };
const rahim = { ...base, id: "6f1c2d3e-4b5a-4c6d-8e7f-0a1b2c3d4e51", name: "রহিম", phone: "01711111111", pin: "1111", active: true };
const karim = { ...base, id: "6f1c2d3e-4b5a-4c6d-8e7f-0a1b2c3d4e52", name: "করিম", phone: "01722222222", pin: "2222", active: false };
const jamal = { ...base, id: "6f1c2d3e-4b5a-4c6d-8e7f-0a1b2c3d4e53", name: "জামাল", phone: "01733333333", pin: "3333", active: true, role: "admin", can_manage: false, can_set_role: false };

type Call = { url: string; method: string; body: unknown };
function stubFetch(staff: object[], replies: Record<string, [number, object]> = {}) {
  const calls: Call[] = [];
  vi.stubGlobal("fetch", vi.fn(async (url: string, init?: RequestInit) => {
    const method = init?.method ?? "GET";
    calls.push({ url, method, body: init?.body ? JSON.parse(String(init.body)) : undefined });
    const [status, body] = replies[`${method} ${url}`] ?? (url.startsWith("/api/employees?") ? [200, staff] : url === "/api/me" ? [200, { role: "admin", owner: false }] : [404, { error: "x" }]);
    return new Response(JSON.stringify(body), { status });
  }));
  return calls;
}

beforeEach(async () => {
  await db.session.put({ id: "main", token: "tok", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
  Object.assign(state, { online: true, role: "admin" });
});
afterEach(() => vi.unstubAllGlobals());

describe("কর্মচারী", () => {
  it("lists all staff, switched-off ones under বন্ধ আছে, with a floating নতুন কর্মচারী", async () => {
    const calls = stubFetch([rahim, karim]);
    render(<EmployeesPage />);
    expect(await screen.findByText("রহিম")).toBeInTheDocument();
    expect(calls[0]?.url).toBe("/api/employees?all=1");
    expect(screen.getByText("বন্ধ আছে")).toBeInTheDocument();
    expect(screen.getByText("করিম").closest("button")).toHaveClass("is-off");
    expect(screen.getByRole("button", { name: /নতুন কর্মচারী/ })).toHaveClass("staff-fab");
  });

  it("এডিট sends only what changed, then says সেভ হয়েছে", async () => {
    const calls = stubFetch([rahim], {
      [`POST /api/employees/${rahim.id}/name`]: [200, { name: "রহিম মিয়া" }],
      [`POST /api/employees/${rahim.id}/pin`]: [200, { pin: "4444" }],
    });
    render(<EmployeesPage />);
    fireEvent.click(await screen.findByText("রহিম"));
    fireEvent.click(screen.getByRole("button", { name: /এডিট/ }));
    fireEvent.change(screen.getByLabelText("কর্মচারীর নাম"), { target: { value: " রহিম মিয়া " } });
    fireEvent.change(screen.getByLabelText("কর্মচারীর নতুন পিন"), { target: { value: "৪৪৪৪" } });
    fireEvent.click(screen.getByRole("button", { name: "সেভ করুন" }));
    expect(await screen.findByText("সেভ হয়েছে")).toBeInTheDocument();
    const posts = calls.filter((c) => c.method === "POST");
    expect(posts.map((c) => [c.url, c.body])).toEqual([
      [`/api/employees/${rahim.id}/name`, { name: "রহিম মিয়া" }],
      [`/api/employees/${rahim.id}/pin`, { pin: "4444" }],
    ]);
    expect(screen.getByText("রহিম মিয়া")).toBeInTheDocument();
  });

  it("এডিট shows name_taken and a bad PIN", async () => {
    stubFetch([rahim], { [`POST /api/employees/${rahim.id}/name`]: [409, { error: "name_taken" }] });
    render(<EmployeesPage />);
    fireEvent.click(await screen.findByText("রহিম"));
    fireEvent.click(screen.getByRole("button", { name: /এডিট/ }));
    fireEvent.change(screen.getByLabelText("কর্মচারীর নতুন পিন"), { target: { value: "12" } });
    fireEvent.click(screen.getByRole("button", { name: "সেভ করুন" }));
    expect(await screen.findByText("৪ সংখ্যার পিন দিন")).toBeInTheDocument();
    fireEvent.change(screen.getByLabelText("কর্মচারীর নতুন পিন"), { target: { value: "" } });
    fireEvent.change(screen.getByLabelText("কর্মচারীর নাম"), { target: { value: "করিম" } });
    fireEvent.click(screen.getByRole("button", { name: "সেভ করুন" }));
    expect(await screen.findByText("এই নাম আছে")).toBeInTheDocument();
  });

  it("বন্ধ করুন asks first, then shows বন্ধ আছে and আবার চালু করুন", async () => {
    const calls = stubFetch([rahim], {
      [`POST /api/employees/${rahim.id}/active`]: [200, { active: false }],
    });
    render(<EmployeesPage />);
    fireEvent.click(await screen.findByText("রহিম"));
    fireEvent.click(screen.getByRole("button", { name: /বন্ধ করুন/ }));
    expect(screen.getByRole("alertdialog", { name: "রহিম কে বন্ধ করবেন?" })).toBeInTheDocument();
    fireEvent.click(screen.getByRole("button", { name: "থাক" }));
    expect(calls.some((c) => c.method === "POST")).toBe(false);
    fireEvent.click(screen.getByRole("button", { name: /বন্ধ করুন/ }));
    const dialog = screen.getByRole("alertdialog");
    fireEvent.click(dialog.querySelector("button.bg-destructive") ?? dialog);
    expect(await screen.findByRole("button", { name: /আবার চালু করুন/ })).toBeInTheDocument();
    expect(screen.getByText("বন্ধ আছে")).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: /এডিট/ })).toBeNull();
    expect(calls.find((c) => c.method === "POST")?.body).toEqual({ active: false });
  });

  it("switching on offline says so; a failure says চালু হয়নি", async () => {
    stubFetch([karim], { [`POST /api/employees/${karim.id}/active`]: [500, { error: "x" }] });
    const view = render(<EmployeesPage />);
    fireEvent.click(await screen.findByText("করিম"));
    state.online = false;
    view.rerender(<EmployeesPage />);
    fireEvent.click(screen.getByRole("button", { name: /আবার চালু করুন/ }));
    expect(screen.getByText("চালু করতে ইন্টারনেট লাগবে")).toBeInTheDocument();
    state.online = true;
    view.rerender(<EmployeesPage />);
    fireEvent.click(screen.getByRole("button", { name: /আবার চালু করুন/ }));
    expect(await screen.findByText("চালু হয়নি")).toBeInTheDocument();
  });

  it("an employee sees only শুধু মালিক দেখতে পারেন", () => {
    state.role = "employee";
    stubFetch([]);
    render(<EmployeesPage />);
    expect(screen.getByText("শুধু মালিক দেখতে পারেন।")).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: /নতুন কর্মচারী/ })).toBeNull();
  });
});

describe("অ্যাডমিন (ADR-0022)", () => {
  const owner = { "GET /api/me": [200, { role: "admin", owner: true }] as [number, object] };

  it("the owner picks অ্যাডমিন when adding someone", async () => {
    const calls = stubFetch([], { ...owner, "POST /api/employees": [200, { id: "x", role: "admin" }] });
    render(<EmployeesPage />);
    fireEvent.click(await screen.findByRole("button", { name: /নতুন কর্মচারী/ }));
    fireEvent.click(await screen.findByRole("button", { name: "অ্যাডমিন" }));
    fireEvent.change(screen.getByLabelText("কর্মচারীর নাম"), { target: { value: "জামাল" } });
    fireEvent.change(screen.getByLabelText("কর্মচারীর ফোন"), { target: { value: "01733333333" } });
    fireEvent.change(screen.getByLabelText("কর্মচারীর পিন"), { target: { value: "1234" } });
    fireEvent.click(screen.getByRole("button", { name: "যোগ করুন" }));
    await screen.findByText("এখনো কোনো কর্মচারী নেই।");
    expect(calls.find((c) => c.method === "POST")?.body).toEqual({ name: "জামাল", phone: "01733333333", pin: "1234", role: "admin" });
  });

  it("an admin who isn't the owner sees no ভূমিকা choice", async () => {
    stubFetch([]);
    render(<EmployeesPage />);
    fireEvent.click(await screen.findByRole("button", { name: /নতুন কর্মচারী/ }));
    expect(screen.getByLabelText("কর্মচারীর নাম")).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: "অ্যাডমিন" })).toBeNull();
  });

  it("an admin row says অ্যাডমিন; without can_manage there is no এডিট or বন্ধ করুন", async () => {
    stubFetch([jamal]);
    render(<EmployeesPage />);
    expect(await screen.findByText("অ্যাডমিন")).toBeInTheDocument();
    fireEvent.click(screen.getByText("জামাল"));
    expect(screen.queryByRole("button", { name: /এডিট/ })).toBeNull();
    expect(screen.queryByRole("button", { name: /বন্ধ করুন/ })).toBeNull();
  });

  it("the owner's এডিট sends the role last, only when it changed", async () => {
    const managed = { ...rahim, role: "employee", can_manage: true, can_set_role: true };
    const calls = stubFetch([managed], {
      ...owner,
      [`POST /api/employees/${rahim.id}/name`]: [200, { name: "রহিম মিয়া" }],
      [`POST /api/employees/${rahim.id}/role`]: [200, { role: "admin" }],
    });
    render(<EmployeesPage />);
    fireEvent.click(await screen.findByText("রহিম"));
    fireEvent.click(screen.getByRole("button", { name: /এডিট/ }));
    fireEvent.change(screen.getByLabelText("কর্মচারীর নাম"), { target: { value: "রহিম মিয়া" } });
    fireEvent.click(screen.getByRole("button", { name: "অ্যাডমিন" }));
    fireEvent.click(screen.getByRole("button", { name: "সেভ করুন" }));
    expect(await screen.findByText("সেভ হয়েছে")).toBeInTheDocument();
    expect(calls.filter((c) => c.method === "POST").map((c) => [c.url, c.body])).toEqual([
      [`/api/employees/${rahim.id}/name`, { name: "রহিম মিয়া" }],
      [`/api/employees/${rahim.id}/role`, { role: "admin" }],
    ]);
    expect(screen.getByText("অ্যাডমিন")).toBeInTheDocument();
  });

  it("without can_set_role the এডিট form has no ভূমিকা", async () => {
    stubFetch([{ ...rahim, role: "employee", can_manage: true, can_set_role: false }]);
    render(<EmployeesPage />);
    fireEvent.click(await screen.findByText("রহিম"));
    fireEvent.click(screen.getByRole("button", { name: /এডিট/ }));
    expect(screen.queryByRole("button", { name: "অ্যাডমিন" })).toBeNull();
  });
});
