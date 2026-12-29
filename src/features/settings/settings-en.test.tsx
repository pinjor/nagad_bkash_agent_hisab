import "fake-indexeddb/auto";
import { render, screen } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { LangRoot, setCurrentLang } from "@/i18n/current";
import { SettingsPage } from "@/features/settings/Settings";
import { activityLine } from "@/features/employees/staff-shared";

// সেটিংস and কর্মচারী in English (ADR-0026).
const state = { settings: { digits: "en", lang: "en" } as Record<string, unknown>, online: false, role: "admin", syncNow: vi.fn(async () => {}), shopName: "আমার দোকান", userName: "মালিক" };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("@tanstack/react-router", () => ({ Link: ({ to, children }: { to: string; children: unknown }) => <a href={to}>{children as never}</a> }));

beforeEach(async () => {
  vi.stubGlobal("matchMedia", vi.fn(() => ({ matches: false, addEventListener: () => undefined, removeEventListener: () => undefined })));
  await db.settings.put({ id: "main", shop_name: "আমার দোকান", owner_name: "", digits: "en", lang: "en", configured: true, privacy_default: false, voice_on: false, updated_at: 1, failed_attempts: 0, blocked_until: 0 });
});
afterEach(() => { vi.unstubAllGlobals(); setCurrentLang("bn"); });

const at = "2026-12-27T10:30:00.000Z";

describe("সেটিংস in English", () => {
  it("names the settings in English, and the default shop name too", async () => {
    render(<LangRoot lang="en"><SettingsPage /></LangRoot>);
    expect(await screen.findByRole("heading", { name: "Language" })).toBeTruthy();
    expect(screen.getByRole("heading", { name: "Theme" })).toBeTruthy();
    expect(screen.getByText("Shop name")).toBeTruthy();
    expect(screen.getByText("My shop")).toBeTruthy();
    expect(screen.getAllByText("Log out").length).toBeGreaterThan(0);
    expect(screen.getByRole("button", { name: "Light" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Dark" })).toBeTruthy();
  });

  it("English, then Bangla, shows today's Bangla", async () => {
    const { rerender } = render(<LangRoot lang="en"><SettingsPage /></LangRoot>);
    expect(await screen.findByRole("heading", { name: "Language" })).toBeTruthy();
    rerender(<LangRoot lang="bn"><SettingsPage /></LangRoot>);
    expect(await screen.findByRole("heading", { name: "ভাষা" })).toBeTruthy();
    expect(screen.getByText("আমার দোকান")).toBeTruthy();
  });
});

describe("কর্মচারী in English", () => {
  it("writes a staff member's work in English", () => {
    setCurrentLang("en");
    expect(activityLine({ at, kind: "person", detail: "Karim", amount_paisa: 0 }, "en")).toBe("New person Karim · 27 Dec, 4:30 PM");
    expect(activityLine({ at, kind: "loan", detail: "lend", amount_paisa: 50000 }, "en")).toBe("Lent ৳ 500 · 27 Dec, 4:30 PM");
    expect(activityLine({ at, kind: "txn", detail: "CASH_IN", amount_paisa: 50000, phone: "01711111111" }, "en")).toBe("Cash in ৳ 500 · 01711111111 · 27 Dec, 4:30 PM");
    expect(activityLine({ at, kind: "txn", detail: "OPENING", amount_paisa: 50000 }, "en")).toBe("Set the opening balance ৳ 500 · 27 Dec, 4:30 PM");
  });
});
