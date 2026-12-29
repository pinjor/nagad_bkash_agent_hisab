import "fake-indexeddb/auto";
import { fireEvent, render, screen } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { LangRoot, setCurrentLang } from "@/i18n/current";
import { People } from "@/features/people/People";
import { statusText, wrote, type Loan } from "@/features/people/khata-shared";

// খাতা in English (ADR-0026).
const state = { settings: { digits: "en" }, online: true, role: "admin", syncNow: vi.fn(async () => {}), totals: {}, hidden: false };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Shell", () => ({ usePageBack: () => {}, usePageTitle: () => {} }));

const P = "44444444-4444-4444-8444-444444444444";
const at = "2026-12-27T04:30:00.000Z";
const loan = { id: "55555555-5555-4555-8555-555555555555", person_id: P, person_name: "রহিম", direction: "lend", principal_paisa: 50000, remaining_paisa: 30000, pocket_id: "CASH", opened_at: at, due_at: null, closed_at: null, status: "partial", writer: "মালিক",
  events: [{ id: "77777777-7777-4777-8777-777777777777", type: "open", amount_paisa: 50000, at }] };

beforeEach(async () => {
  vi.stubGlobal("fetch", vi.fn(async (url: string) => {
    if (url === "/api/people") return Response.json([{ id: P, name: "রহিম", phone: "01711111111", writer: "মালিক" }]);
    if (url === "/api/loans") return Response.json([loan]);
    return Response.json({});
  }));
  await Promise.all([db.people.clear(), db.loans.clear(), db.loan_events.clear()]);
  await db.session.put({ id: "main", token: "tok", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
});
afterEach(() => { vi.unstubAllGlobals(); setCurrentLang("bn"); });

describe("খাতা in English", () => {
  it("shows the loan form in English", () => {
    render(<LangRoot lang="en"><People /></LangRoot>);
    expect(screen.getByRole("button", { name: "View ledger" })).toBeTruthy();
    expect(screen.getAllByRole("button", { name: "New loan" }).length).toBeGreaterThan(0);
    expect(screen.getByRole("button", { name: "Lent" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Borrowed" })).toBeTruthy();
    expect(screen.getByLabelText("With whom")).toBeTruthy();
  });

  it("shows a person's loans in English", async () => {
    render(<LangRoot lang="en"><People /></LangRoot>);
    fireEvent.click(screen.getByRole("button", { name: "View ledger" }));
    fireEvent.click(await screen.findByRole("button", { name: /রহিম/ }, { timeout: 5000 }));
    await screen.findByRole("heading", { name: "রহিম" }, { timeout: 5000 });
    expect(screen.getByText("Still due")).toBeTruthy();
    expect(screen.getByText("Total was")).toBeTruthy();
    expect(screen.getByText("History")).toBeTruthy();
    expect(screen.getByRole("button", { name: "Edit person" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Delete person" })).toBeTruthy();
  });

  it("names a loan's state in English", () => {
    setCurrentLang("en");
    const base = loan as unknown as Loan;
    expect(statusText({ ...base, status: "partial" })).toBe("Partly repaid");
    expect(statusText({ ...base, status: "closed" })).toBe("Repaid");
    expect(statusText({ ...base, status: "open" })).toBe("Open");
    expect(statusText({ ...base, pending: true })).toBe("On this phone, sent later");
    expect(wrote("")).toBe("Writer unknown");
  });

  it("English, then Bangla, shows today's Bangla", () => {
    const { rerender } = render(<LangRoot lang="en"><People /></LangRoot>);
    expect(screen.getByRole("button", { name: "View ledger" })).toBeTruthy();
    rerender(<LangRoot lang="bn"><People /></LangRoot>);
    expect(screen.getByRole("button", { name: "খাতা দেখি" })).toBeTruthy();
    expect(wrote("")).toBe("কে লিখেছে জানা নেই");
  });
});
