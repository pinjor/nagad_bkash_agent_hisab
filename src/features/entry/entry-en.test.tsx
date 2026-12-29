import "fake-indexeddb/auto";
import { fireEvent, render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { LangRoot, setCurrentLang } from "@/i18n/current";
import { Entry } from "@/features/entry/Entry";
import { emptyTothy, kindLabel, tothyError } from "@/features/entry/tothy";

// নতুন হিসাব in English (ADR-0026).
const state = { settings: { digits: "en" }, online: true, role: "admin", hidden: false, totals: { CASH: 100000 }, syncNow: async () => {} };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Shell", () => ({ usePageBack: () => {}, usePageTitle: () => {} }));
afterEach(() => setCurrentLang("bn"));

const english = () => render(<LangRoot lang="en"><Entry /></LangRoot>);

describe("নতুন হিসাব in English", () => {
  it("labels the form in English", () => {
    english();
    expect(screen.getByRole("group", { name: "Type" })).toBeTruthy();
    expect(screen.getByRole("group", { name: "Pocket" })).toBeTruthy();
    expect(screen.getByLabelText("Amount")).toBeTruthy();
    expect(screen.getByLabelText("Phone")).toBeTruthy();
    expect(screen.getByRole("button", { name: /Cash in/ })).toBeTruthy();
    expect(screen.getByRole("button", { name: /Cash out/ })).toBeTruthy();
    expect(screen.getByRole("button", { name: /bKash/ })).toBeTruthy();
    fireEvent.click(screen.getByRole("button", { name: /Pharmacy/ }));
    expect(screen.getByLabelText("Medicine name")).toBeTruthy();
    expect(screen.getByLabelText("Quantity")).toBeTruthy();
    fireEvent.click(screen.getByRole("button", { name: /Mobile/ }));
    expect(screen.getByLabelText("Phone model")).toBeTruthy();
  });

  it("says what is missing, in English", () => {
    english();
    fireEvent.click(screen.getByRole("button", { name: "Next" }));
    expect(screen.getByText("Enter the amount")).toBeTruthy();
  });

  it("names photo kinds and info problems in English", () => {
    setCurrentLang("en");
    expect([kindLabel.nid, kindLabel.photo, kindLabel.birth, kindLabel.other]).toEqual(["NID", "Photo", "Birth certificate", "Other"]);
    expect(tothyError({ ...emptyTothy(true), phone: "01711111111" }, "CASH")).toBe("Enter the name");
    expect(tothyError({ ...emptyTothy(true), name: "R", phone: "1" }, "PHARMA")).toBe("Phone number is 11 digits, starting with 01");
  });

  it("English, then Bangla, shows today's Bangla", () => {
    const { rerender } = english();
    expect(screen.getByRole("group", { name: "Type" })).toBeTruthy();
    rerender(<LangRoot lang="bn"><Entry /></LangRoot>);
    expect(screen.getByRole("group", { name: "ধরন" })).toBeTruthy();
    expect(screen.getByRole("button", { name: /টাকা ঢুকেছে/ })).toBeTruthy();
    expect(kindLabel.nid).toBe("এনআইডি");
  });
});
