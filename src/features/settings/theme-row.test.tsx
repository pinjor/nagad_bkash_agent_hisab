import "fake-indexeddb/auto";
import { fireEvent, render, screen } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { SettingsPage } from "@/features/settings/Settings";

// সেটিংস → থিম (ADR-0025).
const state = { settings: { digits: "bn" } as Record<string, unknown>, online: false, role: "admin", syncNow: vi.fn(async () => {}), shopName: "দোকান", userName: "মালিক" };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("@tanstack/react-router", () => ({ Link: ({ to, children }: { to: string; children: unknown }) => <a href={to}>{children as never}</a> }));

beforeEach(async () => {
  state.settings = { digits: "bn" };
  vi.stubGlobal("matchMedia", vi.fn(() => ({ matches: false, addEventListener: () => undefined, removeEventListener: () => undefined })));
  await db.settings.put({ id: "main", shop_name: "দোকান", owner_name: "মালিক", digits: "bn", configured: true, privacy_default: false, voice_on: false, updated_at: 1, failed_attempts: 0, blocked_until: 0 });
});
afterEach(() => { vi.unstubAllGlobals(); localStorage.clear(); document.documentElement.classList.remove("dark"); });

describe("সেটিংস → থিম", () => {
  it("offers সিস্টেম, লাইট and ডার্ক, with লাইট chosen by default", async () => {
    render(<SettingsPage />);
    expect(await screen.findByRole("heading", { name: "থিম" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "সিস্টেম" }).getAttribute("aria-pressed")).toBe("false");
    expect(screen.getByRole("button", { name: "লাইট" }).getAttribute("aria-pressed")).toBe("true");
    expect(screen.getByRole("button", { name: "ডার্ক" }).getAttribute("aria-pressed")).toBe("false");
  });

  it("ডার্ক turns the page dark at once and is saved on this phone", async () => {
    render(<SettingsPage />);
    fireEvent.click(await screen.findByRole("button", { name: "ডার্ক" }));
    expect(document.documentElement.classList.contains("dark")).toBe(true);
    expect(localStorage.getItem("hisab-theme")).toBe("dark");
    await vi.waitFor(async () => expect((await db.settings.get("main"))?.theme).toBe("dark"));
  });

  it("shows the saved choice", async () => {
    state.settings = { digits: "bn", theme: "system" };
    render(<SettingsPage />);
    expect((await screen.findByRole("button", { name: "সিস্টেম" })).getAttribute("aria-pressed")).toBe("true");
  });
});
