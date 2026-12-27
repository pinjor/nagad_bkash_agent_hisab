import "fake-indexeddb/auto";
import { fireEvent, render, screen, waitFor, within } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { taka } from "@/features/foundations/money";
import { People } from "@/features/people/People";

// খাতা owner edit and বাতিল (ADR-0018).
const state = { settings: { digits: "bn" }, online: true, role: "admin", syncNow: vi.fn(async () => {}), totals: {}, hidden: false };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Shell", () => ({ usePageBack: () => {}, usePageTitle: () => {} }));

const P = "44444444-4444-4444-8444-444444444444";
const L1 = "55555555-5555-4555-8555-555555555555";
const L2 = "66666666-6666-4666-8666-666666666666";
const E1 = "77777777-7777-4777-8777-777777777777";
const at = "2026-12-27T04:30:00.000Z";
type Call = { url: string; method: string; body: unknown };

function stub(overrides: Record<string, () => Response> = {}) {
  const calls: Call[] = [];
  vi.stubGlobal("fetch", vi.fn(async (url: string, init?: RequestInit) => {
    const method = init?.method ?? "GET";
    calls.push({ url, method, body: init?.body ? JSON.parse(String(init.body)) : undefined });
    const key = `${method} ${url}`;
    if (overrides[key]) return overrides[key]!();
    if (key === "GET /api/people") return Response.json([{ id: P, name: "রহিম", phone: "01711111111", writer: "মালিক" }]);
    if (key === "GET /api/loans") return Response.json([
      { id: L1, person_id: P, person_name: "রহিম", direction: "lend", principal_paisa: 50000, remaining_paisa: 30000, pocket_id: "CASH", opened_at: at, due_at: null, closed_at: null, status: "partial", writer: "মালিক",
        events: [{ id: crypto.randomUUID(), type: "open", amount_paisa: 50000, at }, { id: E1, type: "repayment", amount_paisa: 20000, at }] },
      { id: L2, person_id: P, person_name: "রহিম", direction: "borrow", principal_paisa: 10000, remaining_paisa: 10000, pocket_id: "BKASH", opened_at: at, due_at: null, closed_at: null, status: "open", writer: "মালিক",
        events: [{ id: crypto.randomUUID(), type: "open", amount_paisa: 10000, at }] },
    ]);
    if (method === "POST") return Response.json({ id: "ok" });
    return Response.json({});
  }));
  return calls;
}
const posts = (calls: Call[]) => calls.filter((c) => c.method === "POST");
const loanCard = (id: string) => document.querySelector(`[data-loan="${id}"]`) as HTMLElement;

async function openPerson() {
  render(<People />);
  fireEvent.click(screen.getByRole("button", { name: "খাতা দেখি" }));
  fireEvent.click(await screen.findByRole("button", { name: /রহিম/ }, { timeout: 5000 }));
  await screen.findByRole("heading", { name: "রহিম" }, { timeout: 5000 });
}

beforeEach(async () => {
  state.role = "admin"; state.online = true; state.syncNow.mockClear();
  await Promise.all([db.transactions.clear(), db.people.clear(), db.loans.clear(), db.loan_events.clear(), db.txn_legs.clear()]);
  await db.session.put({ id: "main", token: "tok", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
});
afterEach(() => vi.unstubAllGlobals());

describe("খাতা person (owner)", () => {
  it("এডিট saves the name and phone and reloads", async () => {
    const calls = stub();
    await openPerson();
    fireEvent.click(screen.getByRole("button", { name: "মানুষ এডিট" }));
    const sheet = await screen.findByRole("dialog", { name: "মানুষ এডিট" });
    expect(within(sheet).getByLabelText("নাম")).toHaveValue("রহিম");
    fireEvent.change(within(sheet).getByLabelText("নাম"), { target: { value: "রহিম মিয়া" } });
    fireEvent.change(within(sheet).getByLabelText("ফোন"), { target: { value: "01722222222" } });
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    expect(await screen.findByText("বদলানো হয়েছে")).toBeInTheDocument();
    expect(posts(calls)).toEqual([{ url: `/api/people/${P}/edit`, method: "POST", body: { name: "রহিম মিয়া", phone: "01722222222" } }]);
    await waitFor(() => expect(calls.filter((c) => c.url === "/api/loans").length).toBeGreaterThan(1));
  });

  it("মুছুন names how many loans and repayments go, then closes the page", async () => {
    const calls = stub();
    await openPerson();
    fireEvent.click(screen.getByRole("button", { name: "মানুষ মুছুন" }));
    const ask = await screen.findByRole("alertdialog", { name: "রহিম কে মুছবেন?" });
    expect(within(ask).getByText("২টি ধার আর ১টি ফেরত বাতিল হবে। টাকা পকেটে ফিরে যাবে।")).toBeInTheDocument();
    fireEvent.click(within(ask).getByRole("button", { name: "মুছুন" }));
    await waitFor(() => expect(screen.queryByRole("heading", { name: "রহিম" })).toBeNull());
    expect(posts(calls).map((c) => c.url)).toEqual([`/api/people/${P}/delete`]);
    expect(state.syncNow).toHaveBeenCalled();
  });

  it("a refused delete says why and stays on the page", async () => {
    stub({ [`POST /api/people/${P}/delete`]: () => Response.json({ error: "over_balance" }, { status: 409 }) });
    await openPerson();
    fireEvent.click(screen.getByRole("button", { name: "মানুষ মুছুন" }));
    fireEvent.click(within(await screen.findByRole("alertdialog")).getByRole("button", { name: "মুছুন" }));
    expect(await screen.findByText("মোট ব্যালেন্স শূন্যের নিচে যাবে")).toBeInTheDocument();
    expect(screen.getByRole("heading", { name: "রহিম" })).toBeInTheDocument();
  });
});

describe("খাতা loan and repayment (owner)", () => {
  it("ধার এডিট sends amount, pocket and due date", async () => {
    const calls = stub();
    await openPerson();
    fireEvent.click(within(loanCard(L1)).getByRole("button", { name: "ধার এডিট" }));
    const sheet = await screen.findByRole("dialog", { name: "ধার এডিট" });
    expect(within(sheet).getByLabelText("টাকার পরিমাণ")).toHaveValue("500");
    fireEvent.change(within(sheet).getByLabelText("টাকার পরিমাণ"), { target: { value: "600" } });
    fireEvent.click(within(sheet).getByRole("button", { name: "বিকাশ" }));
    fireEvent.change(within(sheet).getByLabelText("কবে ফেরত আশা"), { target: { value: "2027-01-05" } });
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    expect(await screen.findByText("বদলানো হয়েছে")).toBeInTheDocument();
    expect(posts(calls)).toEqual([{ url: `/api/loans/${L1}/edit`, method: "POST", body: { principal_paisa: 60000, pocket_id: "BKASH", due_at: Date.parse("2027-01-05T18:00:00+06:00") } }]);
  });

  it("below what was repaid is caught before sending, and the server's refusal names the amount too", async () => {
    const calls = stub({ [`POST /api/loans/${L1}/edit`]: () => Response.json({ error: "below_repaid" }, { status: 409 }) });
    await openPerson();
    fireEvent.click(within(loanCard(L1)).getByRole("button", { name: "ধার এডিট" }));
    const sheet = await screen.findByRole("dialog", { name: "ধার এডিট" });
    fireEvent.change(within(sheet).getByLabelText("টাকার পরিমাণ"), { target: { value: "150" } });
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    expect(await within(sheet).findByText(`ফেরত হয়েছে ${taka(20000, "bn")}, এর কম করা যাবে না`)).toBeInTheDocument();
    expect(posts(calls)).toEqual([]);
    fireEvent.change(within(sheet).getByLabelText("টাকার পরিমাণ"), { target: { value: "250" } });
    fireEvent.click(within(sheet).getByRole("button", { name: "সেভ করুন" }));
    expect(await within(sheet).findByText(`ফেরত হয়েছে ${taka(20000, "bn")}, এর কম করা যাবে না`)).toBeInTheDocument();
    expect(posts(calls)).toHaveLength(1);
  });

  it("a borrow can't move to ফ্লেক্সিলোড, ফার্মেসি or মোবাইল", async () => {
    stub();
    await openPerson();
    fireEvent.click(within(loanCard(L2)).getByRole("button", { name: "ধার এডিট" }));
    const sheet = await screen.findByRole("dialog", { name: "ধার এডিট" });
    for (const name of ["ফ্লেক্সিলোড", "ফার্মেসি", "মোবাইল"]) expect(within(sheet).queryByRole("button", { name })).toBeNull();
    expect(within(sheet).getByRole("button", { name: "বিকাশ" })).toHaveAttribute("aria-pressed", "true");
  });

  it("ধার মুছুন says its repayments go too", async () => {
    const calls = stub();
    await openPerson();
    fireEvent.click(within(loanCard(L1)).getByRole("button", { name: "ধার মুছুন" }));
    const ask = await screen.findByRole("alertdialog", { name: "এই ধার বাতিল করবেন?" });
    expect(within(ask).getByText("এর ১টি ফেরতও বাতিল হবে। টাকা পকেটে ফিরে যাবে।")).toBeInTheDocument();
    fireEvent.click(within(ask).getByRole("button", { name: "মুছুন" }));
    expect(await screen.findByText("বাতিল হয়েছে")).toBeInTheDocument();
    expect(posts(calls).map((c) => c.url)).toEqual([`/api/loans/${L1}/void`]);
  });

  it("a loan with no repayments just says the money goes back", async () => {
    stub();
    await openPerson();
    fireEvent.click(within(loanCard(L2)).getByRole("button", { name: "ধার মুছুন" }));
    expect(within(await screen.findByRole("alertdialog")).getByText("টাকা পকেটে ফিরে যাবে।")).toBeInTheDocument();
  });

  it("ফেরত মুছুন asks, then posts the repayment's void", async () => {
    const calls = stub();
    await openPerson();
    fireEvent.click(within(loanCard(L1)).getByRole("button", { name: "ফেরত মুছুন" }));
    const ask = await screen.findByRole("alertdialog", { name: "এই ফেরত বাতিল করবেন?" });
    expect(within(ask).getByText("বাকি আবার বাড়বে।")).toBeInTheDocument();
    fireEvent.click(within(ask).getByRole("button", { name: "থাক" }));
    expect(posts(calls)).toEqual([]);
    fireEvent.click(within(loanCard(L1)).getByRole("button", { name: "ফেরত মুছুন" }));
    fireEvent.click(within(await screen.findByRole("alertdialog")).getByRole("button", { name: "মুছুন" }));
    expect(await screen.findByText("বাতিল হয়েছে")).toBeInTheDocument();
    expect(posts(calls).map((c) => c.url)).toEqual([`/api/loan-events/${E1}/void`]);
  });

  it("refuses while this device still has rows waiting", async () => {
    const calls = stub();
    await openPerson();
    await db.people.add({ id: crypto.randomUUID(), name: "নতুন", phone: "", created_at: 1, synced: false });
    fireEvent.click(within(loanCard(L1)).getByRole("button", { name: "ধার মুছুন" }));
    fireEvent.click(within(await screen.findByRole("alertdialog")).getByRole("button", { name: "মুছুন" }));
    expect(await screen.findByText("আগে এই ফোনের হিসাব পাঠানো হোক, তারপর আবার চেষ্টা করুন")).toBeInTheDocument();
    expect(posts(calls)).toEqual([]);
  });
});

describe("খাতা for staff", () => {
  it("shows no এডিট or মুছুন", async () => {
    state.role = "employee";
    stub();
    await openPerson();
    expect(screen.queryByRole("button", { name: /এডিট|মুছুন/ })).toBeNull();
  });
});
