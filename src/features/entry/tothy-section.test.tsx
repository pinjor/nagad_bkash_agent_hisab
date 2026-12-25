import "fake-indexeddb/auto";
import { render, screen } from "@testing-library/react";
import { QueryClient } from "@tanstack/react-query";
import { createRouter, rootRouteId } from "@tanstack/react-router";
import { describe, expect, it } from "vitest";
import { TothySection } from "@/features/entry/TothySection";
import { emptyTothy, tothyError, type TothyValue } from "@/features/entry/tothy";
import { mobileItems, sidebarItems } from "@/features/foundations/Shell";
import { routeTree } from "@/routeTree.gen";

const photo = () => ({ kind: "nid" as const, blob: new Blob(["x"], { type: "image/jpeg" }), url: "blob:x" });
const filled = (over: Partial<TothyValue> = {}): TothyValue => ({ ...emptyTothy(true), name: "করিম", ...over });

describe("তথ্য section", () => {
  it("tothyError: closed → null; empty name; PHARMA with a bad own phone; 7 photos", () => {
    expect(tothyError(emptyTothy(false), "BKASH")).toBeNull();
    expect(tothyError(filled({ name: "  " }), "BKASH")).toBe("নাম লিখুন");
    expect(tothyError(filled(), "BKASH")).toBeNull();
    expect(tothyError(filled({ phone: "0171" }), "PHARMA")).toBe("ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে");
    expect(tothyError(filled({ phone: "01722222222" }), "MOBILE")).toBeNull();
    expect(tothyError(filled({ photos: Array.from({ length: 7 }, photo) }), "BKASH")).toBe("ছবি ৬টির বেশি না");
    expect(tothyError(filled({ photos: Array.from({ length: 6 }, photo) }), "BKASH")).toBeNull();
  });

  it("closed shows only the তথ্য যোগ করুন toggle", () => {
    render(<TothySection pocket="BKASH" entryPhone="" value={emptyTothy(false)} onChange={() => {}} online={false} digits="bn" />);
    expect(screen.getByRole("button", { name: /তথ্য যোগ করুন/ })).toHaveAttribute("aria-expanded", "false");
    expect(screen.queryByLabelText("নাম")).toBeNull();
  });

  it("shows its own phone field only for PHARMA and MOBILE", () => {
    const { rerender } = render(<TothySection pocket="BKASH" entryPhone="" value={filled()} onChange={() => {}} online={false} digits="bn" />);
    expect(screen.getByLabelText("নাম")).toBeInTheDocument();
    expect(screen.getByLabelText("ঠিকানা")).toBeInTheDocument();
    expect(screen.getByLabelText("মন্তব্য")).toBeInTheDocument();
    expect(screen.queryByLabelText("গ্রাহকের ফোন")).toBeNull();
    rerender(<TothySection pocket="PHARMA" entryPhone="" value={filled()} onChange={() => {}} online={false} digits="bn" />);
    expect(screen.getByLabelText("গ্রাহকের ফোন")).toBeInTheDocument();
    rerender(<TothySection pocket="MOBILE" entryPhone="" value={filled()} onChange={() => {}} online={false} digits="bn" />);
    expect(screen.getByLabelText("গ্রাহকের ফোন")).toBeInTheDocument();
  });

  it("photo buttons and a kind label per photo", () => {
    render(<TothySection pocket="BKASH" entryPhone="" value={filled({ photos: [photo()] })} onChange={() => {}} online={false} digits="bn" />);
    expect(screen.getByText("ছবি তুলুন")).toBeInTheDocument();
    expect(screen.getByText("গ্যালারি")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "এনআইডি" })).toBeInTheDocument();
  });
});

describe("তথ্য + route", () => {
  it("the sidebar lists তথ্য + right after নতুন হিসাব; the phone bottom bar keeps 5 items", () => {
    expect(sidebarItems.map((i) => i.label).slice(0, 3)).toEqual(["হোম", "নতুন হিসাব", "তথ্য +"]);
    expect(mobileItems.map((i) => i.to)).toEqual(["/", "/entry", "/people", "/reports", "/settings"]);
  });

  it("matches a page for /info", () => {
    const router = createRouter({ routeTree, context: { queryClient: new QueryClient() } });
    expect(router.matchRoutes("/info").at(-1)?.routeId).toBe("/info");
    expect(router.matchRoutes("/info").at(-1)?.routeId).not.toBe(rootRouteId);
  });
});
