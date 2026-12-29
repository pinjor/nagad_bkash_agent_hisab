import "fake-indexeddb/auto";
import { render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { LangRoot, setCurrentLang } from "@/i18n/current";
import { mobileItems, sidebarItems } from "./Shell";
import { Login } from "./Login";
import { ConfirmDialog } from "./ConfirmDialog";
import { ownerError } from "./owner-edit";
import { BACKUP_BAD_RANGE, BACKUP_OFFLINE, backupNote } from "./backup";
import { toPaisa } from "./money";
import { ApiError } from "./sync";

// The shell, login, shared parts and their errors in English (ADR-0026).
vi.mock("@tanstack/react-router", () => ({ useNavigate: () => vi.fn(), Link: ({ children }: { children: unknown }) => children as never, useLocation: () => ({ pathname: "/" }) }));
afterEach(() => setCurrentLang("bn"));

describe("the shell in English", () => {
  it("names the tabs in English", () => {
    setCurrentLang("en");
    expect(sidebarItems.map((item) => item.label)).toEqual(["Home", "New entry", "Info +", "Ledger", "Reports", "Settings"]);
    expect(mobileItems.map((item) => item.label)).toEqual(["Home", "New entry", "Ledger", "Reports", "Settings"]);
  });

  it("shows the login screen in English", () => {
    render(<LangRoot lang="en"><Login online={false} /></LangRoot>);
    expect(screen.getByRole("heading", { name: "Amar Hisab" })).toBeTruthy();
    expect(screen.getByText("Enter your phone number, then your PIN")).toBeTruthy();
    expect(screen.getByRole("button", { name: "Sign in" })).toBeTruthy();
  });

  it("asks before deleting, in English", () => {
    render(<LangRoot lang="en"><ConfirmDialog title="t" body="b" onCancel={() => {}} onConfirm={() => {}} /></LangRoot>);
    expect(screen.getByRole("button", { name: "Delete" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Keep" })).toBeTruthy();
  });
});

describe("shared errors in English", () => {
  it("explains a refused owner change", () => {
    setCurrentLang("en");
    expect(ownerError(new ApiError(409, "over_balance"))).toBe("Total balance would go below zero");
    expect(ownerError(new ApiError(409, "already_void"))).toBe("Already voided");
    expect(ownerError(new ApiError(400, "bad_phone"))).toBe("Phone number is 11 digits, starting with 01");
    expect(ownerError(new ApiError(409, "below_repaid"), "৳ 500")).toBe("৳ 500 has been repaid, so it can't be less than that");
    expect(ownerError(new ApiError(500, "boom"))).toBe("Couldn't change it");
    expect(ownerError(new TypeError("fetch"))).toBe("Changes need the internet");
  });

  it("explains backup and money problems", () => {
    setCurrentLang("en");
    expect(BACKUP_OFFLINE()).toBe("Backup needs the internet");
    expect(BACKUP_BAD_RANGE()).toBe("The start date can't be after the end date");
    expect(backupNote(null)).toBe("No backup taken yet");
    expect(backupNote("2026-12-24T09:40:00Z")).toBe("Last backup: 24 Dec, 3:40 PM");
    expect(() => toPaisa("abc")).toThrow("Enter a valid amount");
  });
});

describe("switching back", () => {
  it("English, then Bangla, shows today's Bangla", () => {
    const { rerender } = render(<LangRoot lang="en"><ConfirmDialog title="t" body="b" onCancel={() => {}} onConfirm={() => {}} /></LangRoot>);
    expect(screen.getByRole("button", { name: "Delete" })).toBeTruthy();
    rerender(<LangRoot lang="bn"><ConfirmDialog title="t" body="b" onCancel={() => {}} onConfirm={() => {}} /></LangRoot>);
    expect(screen.getByRole("button", { name: "মুছুন" })).toBeTruthy();
    expect(sidebarItems[0].label).toBe("হোম");
    expect(ownerError(new ApiError(409, "already_void"))).toBe("আগেই বাতিল হয়েছে");
    expect(backupNote(null)).toBe("এখনো ব্যাকআপ নেওয়া হয়নি");
  });
});
