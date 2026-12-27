import "fake-indexeddb/auto";
import { fireEvent, render, screen, waitFor, within } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { taka } from "@/features/foundations/money";
import { Reports } from "@/features/reports/Reports";

const state = { settings: { digits: "bn" }, online: true, role: "admin", syncNow: vi.fn(async () => {}) };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Shell", () => ({ usePageBack: () => {}, usePageTitle: () => {} }));
vi.mock("@tanstack/react-router", () => ({ useNavigate: () => () => {} }));

const today = new Date().toLocaleDateString("en-CA", { timeZone: "Asia/Dhaka" });
const at = new Date().toISOString();
const IN = "11111111-1111-4111-8111-111111111111";
const OUT = "22222222-2222-4222-8222-222222222222";
const LEND = "33333333-3333-4333-8333-333333333333";
type Call = { url: string; method: string; body: unknown };

function stub(overrides: Record<string, () => Response> = {}) {
  const calls: Call[] = [];
  let amount = 50000;
  vi.stubGlobal("fetch", vi.fn(async (url: string, init?: RequestInit) => {
    const method = init?.method ?? "GET";
    const body = init?.body ? JSON.parse(String(init.body)) : undefined;
    calls.push({ url, method, body });
    const key = `${method} ${url.split("?")[0]}`;
    if (overrides[key]) return overrides[key]!();
    if (key === `POST /api/transactions/${IN}/edit`) { amount = (body as { amount_paisa: number }).amount_paisa; return Response.json({ id: IN, ...(body as object) }); }
    if (key === `POST /api/transactions/${IN}/void`) return Response.json({ id: IN, status: "void" });
    if (key === "GET /api/edits") return Response.json([{ action: "edit", before: { amount_paisa: 40000, pocket_id: "CASH", phone: "01711111111", party: "" }, after: { amount_paisa: 50000, pocket_id: "BKASH", phone: "01711111111", party: "" }, actor: "মালিক", at }]);
    return Response.json({ days: [{ date: today, lines: [
      { id: IN, txn_type: "CASH_IN", amount_paisa: amount, created_at: at, actor: "মালিক", pocket_id: "BKASH", phone: "01711111111", party: "", status: "active", edited: true },
      { id: OUT, txn_type: "CASH_OUT", amount_paisa: 20000, created_at: at, actor: "রহিম", pocket_id: "CASH", phone: "01722222222", party: "", status: "void", edited: false },
      { id: LEND, txn_type: "LEND", amount_paisa: 30000, created_at: at, actor: "মালিক", pocket_id: "CASH", phone: "", party: "করিম", status: "active", edited: false },
    ] }] });
  }));
  return calls;
}
const posts = (calls: Call[]) => calls.filter((c) => c.method === "POST");

async function openToday() {
  render(<Reports initial={{ pocket: "", kind: "", range: "" }} />);
  fireEvent.click(await screen.findByRole("button", { name: /৩টি হিসাব|২টি হিসাব/ }));
}

beforeEach(async () => {
  state.role = "admin"; state.online = true; state.syncNow.mockClear();
  await Promise.all([db.transactions.clear(), db.txn_legs.clear()]);
  await db.session.put({ id: "main", token: "tok", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
});
afterEach(() => vi.unstubAllGlobals());

describe("রিপোর্ট: বাতিল and edited lines (ADR-0017)", () => {
  it("asks for বাতিল lines, and leaves them out of counts and totals", async () => {
    const calls = stub();
    render(<Reports initial={{ pocket: "", kind: "", range: "" }} />);
    await waitFor(() => expect(calls.some((c) => c.url.includes("voided=1"))).toBe(true));
    expect(await screen.findByText(/২টি হিসাব/, { selector: ".field-hint" })).toBeInTheDocument();
    const table = document.querySelector(".report-table") as HTMLElement;
    const cell = (label: string) => within(table).getByText(label).closest(".report-cell")!.querySelector("b")!.textContent;
    expect(cell("বের হয়েছে")).toBe(taka(0, "bn"));
    expect(cell("ঢুকেছে")).toBe(taka(50000, "bn"));
  });

  it("greys a বাতিল line with a badge and marks an edited one", async () => {
    stub();
    await openToday();
    const gone = (await screen.findByText("01722222222")).closest("article")!;
    expect(gone).toHaveClass("void");
    expect(within(gone).getByText("বাতিল")).toBeInTheDocument();
    const fixed = screen.getByText("01711111111").closest("article")!;
    expect(within(fixed).getByText("এডিট হয়েছে")).toBeInTheDocument();
  });
});

describe("রিপোর্ট line detail (owner only)", () => {
  it("বাতিল asks first, then posts the void and reloads", async () => {
    const calls = stub();
    await openToday();
    fireEvent.click(screen.getByRole("button", { name: "01711111111 বিস্তারিত" }));
    fireEvent.click(await screen.findByRole("button", { name: /মুছুন/ }));
    const ask = await screen.findByRole("alertdialog", { name: "এই হিসাব বাতিল করবেন?" });
    expect(within(ask).getByText("টাকা পকেটে ফিরে যাবে। রিপোর্টে বাতিল লেখা থাকবে।")).toBeInTheDocument();
    fireEvent.click(within(ask).getByRole("button", { name: "থাক" }));
    expect(posts(calls)).toEqual([]);
    fireEvent.click(screen.getByRole("button", { name: /মুছুন/ }));
    fireEvent.click(within(await screen.findByRole("alertdialog")).getByRole("button", { name: "মুছুন" }));
    expect(await screen.findByText("বাতিল হয়েছে")).toBeInTheDocument();
    expect(posts(calls).map((c) => c.url)).toEqual([`/api/transactions/${IN}/void`]);
    expect(state.syncNow).toHaveBeenCalled();
    await waitFor(() => expect(calls.filter((c) => c.url.startsWith("/api/reports/days")).length).toBeGreaterThan(1));
  });

  it("এডিট sends the new amount, pocket and phone, then shows বদলানো হয়েছে", async () => {
    const calls = stub();
    await openToday();
    fireEvent.click(screen.getByRole("button", { name: "01711111111 বিস্তারিত" }));
    fireEvent.click(await screen.findByRole("button", { name: /এডিট/ }));
    const sheet = await screen.findByRole("dialog", { name: "হিসাব এডিট" });
    expect(within(sheet).getByLabelText("টাকার পরিমাণ")).toHaveValue("500");
    fireEvent.change(within(sheet).getByLabelText("টাকার পরিমাণ"), { target: { value: "700" } });
    fireEvent.click(within(sheet).getByRole("button", { name: "নগদ" }));
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    expect(await screen.findByText("বদলানো হয়েছে")).toBeInTheDocument();
    expect(posts(calls)).toEqual([{ url: `/api/transactions/${IN}/edit`, method: "POST", body: { amount_paisa: 70000, pocket_id: "NAGAD", phone: "01711111111", party: "" } }]);
  });

  it("a refused edit shows the reason and keeps the sheet open", async () => {
    stub({ [`POST /api/transactions/${IN}/edit`]: () => Response.json({ error: "over_balance" }, { status: 409 }) });
    await openToday();
    fireEvent.click(screen.getByRole("button", { name: "01711111111 বিস্তারিত" }));
    fireEvent.click(await screen.findByRole("button", { name: /এডিট/ }));
    const sheet = await screen.findByRole("dialog", { name: "হিসাব এডিট" });
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    expect(await within(sheet).findByText("মোট ব্যালেন্স শূন্যের নিচে যাবে")).toBeInTheDocument();
  });

  it("checks the phone before sending", async () => {
    const calls = stub();
    await openToday();
    fireEvent.click(screen.getByRole("button", { name: "01711111111 বিস্তারিত" }));
    fireEvent.click(await screen.findByRole("button", { name: /এডিট/ }));
    const sheet = await screen.findByRole("dialog", { name: "হিসাব এডিট" });
    fireEvent.change(within(sheet).getByLabelText("ফোন"), { target: { value: "0171" } });
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    expect(await within(sheet).findByText("ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে")).toBeInTheDocument();
    expect(posts(calls)).toEqual([]);
  });

  it("refuses while this device still has entries waiting", async () => {
    const calls = stub();
    await db.transactions.add({ id: crypto.randomUUID(), txn_type: "CASH_IN", amount_paisa: 100, date: today, created_at: 1, updated_at: 1, device_id: "d", synced: false, version: 1, deleted: false, status: "active" });
    await openToday();
    fireEvent.click(screen.getByRole("button", { name: "01711111111 বিস্তারিত" }));
    fireEvent.click(await screen.findByRole("button", { name: /মুছুন/ }));
    fireEvent.click(within(await screen.findByRole("alertdialog")).getByRole("button", { name: "মুছুন" }));
    expect(await screen.findByText("আগে এই ফোনের হিসাব পাঠানো হোক, তারপর আবার চেষ্টা করুন")).toBeInTheDocument();
    expect(posts(calls)).toEqual([]);
  });

  it("shows the change history", async () => {
    stub();
    await openToday();
    fireEvent.click(screen.getByRole("button", { name: "01711111111 বিস্তারিত" }));
    const history = await screen.findByRole("list", { name: "বদলের ইতিহাস" });
    expect(within(history).getByText(new RegExp(`${taka(40000, "bn")} → ${taka(50000, "bn")}`))).toBeInTheDocument();
    expect(within(history).getByText(/হাতে নগদ → বিকাশ/)).toBeInTheDocument();
  });

  it("a loan line points to খাতা, and a বাতিল line has no buttons", async () => {
    stub();
    await openToday();
    fireEvent.click(screen.getByRole("button", { name: "করিম বিস্তারিত" }));
    expect(await screen.findByText("খাতা থেকে বদলান")).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: /এডিট/ })).toBeNull();
    fireEvent.click(screen.getByRole("button", { name: "বন্ধ করুন" }));
    fireEvent.click(screen.getByRole("button", { name: "01722222222 বিস্তারিত" }));
    expect(await screen.findByText("বাতিল হয়েছে")).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: /মুছুন/ })).toBeNull();
  });

  it("staff can't open a line", async () => {
    state.role = "employee";
    stub();
    await openToday();
    expect(await screen.findByText("01711111111")).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: /বিস্তারিত/ })).toBeNull();
  });
});
