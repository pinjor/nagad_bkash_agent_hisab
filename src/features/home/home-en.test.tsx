import "fake-indexeddb/auto";
import { render, screen } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { LangRoot, setCurrentLang } from "@/i18n/current";
import { Home } from "@/features/home/Home";

// হোম in English (ADR-0026).
const state = {
  settings: { digits: "en" }, totals: { CASH: 100000 }, hidden: false, ready: true, role: "admin", configured: false, online: false,
  today: { sale_paisa: 0, cash_out_paisa: 0, lend_paisa: 0, borrow_paisa: 0, txn_count: 0 }, lendOpen: 0, borrowOpen: 0, pending: 2, syncNow: async () => {},
};
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("@tanstack/react-router", () => ({ Link: ({ children }: { children: unknown }) => <a>{children as never}</a> }));
beforeEach(() => { state.role = "admin"; });
afterEach(() => setCurrentLang("bn"));

const english = () => render(<LangRoot lang="en"><Home /></LangRoot>);

describe("হোম in English", () => {
  it("shows the owner's home in English", () => {
    english();
    expect(screen.getByRole("heading", { name: "Today" })).toBeTruthy();
    expect(screen.getByText("Cash in today")).toBeTruthy();
    expect(screen.getByText("Cash out today")).toBeTruthy();
    expect(screen.getByText("Lent today")).toBeTruthy();
    expect(screen.getByText("Borrowed today")).toBeTruthy();
    expect(screen.getByRole("heading", { name: "Today's ledger" })).toBeTruthy();
    expect(screen.getByText("Not on the server yet: 2")).toBeTruthy();
    expect(screen.getByText("A new ledger, a fresh start")).toBeTruthy();
  });

  it("shows staff the new-entry button in English", () => {
    state.role = "employee";
    english();
    expect(screen.getAllByText("New entry").length).toBeGreaterThan(0);
  });

  it("English, then Bangla, shows today's Bangla", () => {
    const { rerender } = english();
    expect(screen.getByRole("heading", { name: "Today" })).toBeTruthy();
    rerender(<LangRoot lang="bn"><Home /></LangRoot>);
    expect(screen.getByRole("heading", { name: "আজকের" })).toBeTruthy();
    expect(screen.getByText("আজ ঢুকেছে")).toBeTruthy();
  });
});
