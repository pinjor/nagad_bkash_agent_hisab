import "fake-indexeddb/auto";
import { fireEvent, render, screen } from "@testing-library/react";
import { describe, expect, it, vi } from "vitest";
import { Entry } from "@/features/entry/Entry";

const state = { settings: { digits: "bn" }, online: true, role: "admin", hidden: false, totals: { CASH: 100000 }, syncNow: async () => {} };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Shell", () => ({ usePageBack: () => {}, usePageTitle: () => {} }));

/** true when a comes before b in the page. */
const before = (a: Element, b: Element) => Boolean(a.compareDocumentPosition(b) & Node.DOCUMENT_POSITION_FOLLOWING);

describe("নতুন হিসাব field order (ADR-0016)", () => {
  it("goes ধরন, পকেট, টাকার পরিমাণ, ফোন", () => {
    render(<Entry />);
    const kinds = screen.getByRole("group", { name: "ধরন" });
    const pockets = screen.getByRole("group", { name: "পকেট" });
    const amount = screen.getByLabelText("টাকার পরিমাণ");
    const phone = screen.getByLabelText("ফোন");
    expect(before(kinds, pockets)).toBe(true);
    expect(before(pockets, amount)).toBe(true);
    expect(before(amount, phone)).toBe(true);
  });

  it("ওষুধ and মোবাইল fields come after the amount", () => {
    render(<Entry />);
    fireEvent.click(screen.getByRole("button", { name: /ফার্মেসি/ }));
    const amount = screen.getByLabelText("টাকার পরিমাণ");
    expect(before(amount, screen.getByLabelText("ওষুধের নাম"))).toBe(true);
    expect(before(screen.getByLabelText("ওষুধের নাম"), screen.getByLabelText("পরিমাণ"))).toBe(true);
    fireEvent.click(screen.getByRole("button", { name: /মোবাইল/ }));
    expect(before(screen.getByLabelText("টাকার পরিমাণ"), screen.getByLabelText("মোবাইলের নাম"))).toBe(true);
  });
});
