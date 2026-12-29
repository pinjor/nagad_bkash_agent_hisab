import "fake-indexeddb/auto";
import { fireEvent, render, screen } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { SettingsPage } from "@/features/settings/Settings";

// সেটিংস → ভাষা: three choices, saved on the account (ADR-0026).
const state = { settings: { digits: "bn" } as Record<string, unknown>, online: false, role: "employee", syncNow: vi.fn(async () => {}), shopName: "দোকান", userName: "রহিম" };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("@tanstack/react-router", () => ({ Link: ({ to, children }: { to: string; children: unknown }) => <a href={to}>{children as never}</a> }));
const chooseLang = vi.hoisted(() => vi.fn(async () => {}));
vi.mock("@/features/foundations/lang", async (real) => ({ ...(await real<object>()), chooseLang }));
vi.mock("../foundations/lang", async (real) => ({ ...(await real<object>()), chooseLang }));

beforeEach(async () => {
  state.settings = { digits: "bn" };
  chooseLang.mockClear();
  vi.stubGlobal("matchMedia", vi.fn(() => ({ matches: false, addEventListener: () => undefined, removeEventListener: () => undefined })));
  await db.settings.put({ id: "main", shop_name: "দোকান", owner_name: "", digits: "bn", configured: true, privacy_default: false, voice_on: false, updated_at: 1, failed_attempts: 0, blocked_until: 0 });
});
afterEach(() => vi.unstubAllGlobals());
const pressed = (name: string) => screen.getByRole("button", { name }).getAttribute("aria-pressed");

describe("সেটিংস → ভাষা", () => {
  it("offers বাংলা, বাংলা (ইংরেজি সংখ্যা) and English; বাংলা by default", async () => {
    render(<SettingsPage />);
    await screen.findByRole("heading", { name: "ভাষা" });
    expect([pressed("বাংলা"), pressed("বাংলা (ইংরেজি সংখ্যা)"), pressed("English")]).toEqual(["true", "false", "false"]);
  });

  it("an account that never chose, on a phone with English digits, shows বাংলা (ইংরেজি সংখ্যা)", async () => {
    state.settings = { digits: "en" };
    render(<SettingsPage />);
    await screen.findByRole("heading", { name: "ভাষা" });
    expect(pressed("বাংলা (ইংরেজি সংখ্যা)")).toBe("true");
  });

  it("shows the saved language and saves a new one", async () => {
    state.settings = { digits: "en", lang: "en" };
    render(<SettingsPage />);
    expect(await screen.findByRole("button", { name: "English" })).toBeTruthy();
    expect(pressed("English")).toBe("true");
    fireEvent.click(screen.getByRole("button", { name: "বাংলা" }));
    expect(chooseLang).toHaveBeenCalledWith("bn");
  });
});
