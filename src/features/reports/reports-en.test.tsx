import "fake-indexeddb/auto";
import { render, screen } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { LangRoot, setCurrentLang } from "@/i18n/current";
import { Reports } from "@/features/reports/Reports";
import { historyText } from "@/features/reports/LineDetail";
import { kindLabel, lineTitle } from "@/features/reports/report-lines";
import { infoKindLabel, rowBadges, type InfoRecord } from "@/features/reports/tothy-list";
import type { EditRecord } from "@/features/foundations/owner-edit";

// রিপোর্ট and তথ্য in English (ADR-0026).
const state = { settings: { digits: "en" }, online: false, role: "admin", syncNow: async () => {} };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Shell", () => ({ usePageBack: () => {}, usePageTitle: () => {} }));
vi.mock("@tanstack/react-router", () => ({ useNavigate: () => () => {} }));

beforeEach(async () => {
  vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify({ days: [] }), { status: 200 })));
  await db.session.put({ id: "main", token: "tok", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
});
afterEach(() => { vi.unstubAllGlobals(); setCurrentLang("bn"); });

const at = "2026-12-27T10:30:00.000Z";
const edit = (before: object, after: object, actor = "Rahim"): EditRecord => ({ action: "edit", before: before as never, after: after as never, actor, at });

describe("রিপোর্ট in English", () => {
  it("shows the offline note and an empty filter in English", async () => {
    render(<LangRoot lang="en"><Reports /></LangRoot>);
    expect(await screen.findByText("Offline. Showing what's on this phone.")).toBeTruthy();
    expect(screen.getAllByText("Filter").length).toBeGreaterThan(0);
  });

  it("names kinds and lines in English", () => {
    setCurrentLang("en");
    expect([kindLabel["CASH_IN"], kindLabel["CASH_OUT"], kindLabel["FLEXI"], kindLabel["LEND"], kindLabel["REPAY_IN"]]).toEqual(["Cash in", "Cash out", "Flexiload", "Lent", "Repayment received"]);
    expect(lineTitle({ txn_type: "LEND", pocket_id: "CASH", party: "" })).toBe("No name");
    expect(lineTitle({ txn_type: "CASH_IN", pocket_id: "CASH", phone: "" })).toBe("No phone");
    expect(infoKindLabel["CASH_OUT"]).toBe("Cash out");
  });

  it("writes the change history in English", () => {
    setCurrentLang("en");
    expect(historyText({ action: "void", before: {} as never, after: {} as never, actor: "", at }, "en")).toBe("Voided · Changed by unknown · 27 December, 4:30 PM");
    expect(historyText(edit({ amount_paisa: 40000, pocket_id: "CASH" }, { amount_paisa: 50000, pocket_id: "BKASH" }), "en"))
      .toBe("Edited: amount ৳ 400 → ৳ 500, pocket Cash → bKash · Rahim · 27 December, 4:30 PM");
    expect(historyText(edit({ amount_paisa: 1 }, { amount_paisa: 1 }), "en")).toBe("Edited: nothing changed · Rahim · 27 December, 4:30 PM");
  });

  it("badges info rows in English", () => {
    setCurrentLang("en");
    const record = { status: "void", pending: true, phone: "01711111111" } as unknown as InfoRecord;
    expect(rowBadges(record, new Set(["01711111111"]))).toEqual(["Voided", "On this phone", "Photos not sent yet"]);
  });

  it("English, then Bangla, shows today's Bangla", async () => {
    const { rerender } = render(<LangRoot lang="en"><Reports /></LangRoot>);
    expect(await screen.findByText("Offline. Showing what's on this phone.")).toBeTruthy();
    rerender(<LangRoot lang="bn"><Reports /></LangRoot>);
    expect(await screen.findByText("অফলাইন। ফোনে যা আছে সেটাই দেখাচ্ছে।")).toBeTruthy();
    expect(kindLabel["CASH_IN"]).toBe("টাকা ঢুকেছে");
  });
});
