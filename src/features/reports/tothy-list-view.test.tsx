import "fake-indexeddb/auto";
import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db, queueEntry, queuePhotos } from "@/features/foundations/db";
import { TothyList } from "@/features/reports/TothyList";

const state = { settings: { digits: "bn" }, online: false, role: "employee", syncNow: async () => {} };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("@tanstack/react-router", () => ({ Link: ({ children, to }: { children: unknown; to: string }) => <a href={to}>{children as never}</a> }));

const server = { txn_id: "6f1c2d3e-4b5a-4c6d-8e7f-0a1b2c3d4e5f", date: "2026-12-25", created_at: 1766556000000, txn_type: "CASH_OUT", amount_paisa: 50000, pocket_id: "NAGAD", status: "void", phone: "01733333333", name: "রহিম", address: "খুলনা", remarks: "", writer: "লিটন", photo_count: 1 };

function stubFetch(photos: { id: string; kind: string }[]) {
  const urls: string[] = [];
  vi.stubGlobal("fetch", vi.fn(async (url: string) => {
    urls.push(url);
    if (url.startsWith("/api/info")) return new Response(JSON.stringify({ records: [server] }), { status: 200 });
    if (url.startsWith("/api/customers/")) return new Response(JSON.stringify({ found: true, photo_count: photos.length || 1, photos }), { status: 200 });
    if (url.startsWith("/api/photos/")) return new Response(new Blob([new Uint8Array([1])], { type: "image/jpeg" }), { status: 200 });
    return new Response("{}", { status: 404 });
  }));
  return urls;
}

beforeEach(async () => {
  await Promise.all([db.transactions.clear(), db.txn_legs.clear(), db.txn_info.clear(), db.photos.clear()]);
  await db.session.put({ id: "main", token: "tok", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
  Object.assign(state, { online: false, role: "employee" });
  Object.assign(URL, { createObjectURL: () => "blob:test", revokeObjectURL: () => {} });
});
afterEach(() => vi.unstubAllGlobals());

describe("রিপোর্ট → তথ্য", () => {
  it("an empty list says এখনো কোনো তথ্য নেই and offers তথ্য +", async () => {
    render(<TothyList />);
    expect(await screen.findByText("এখনো কোনো তথ্য নেই")).toBeInTheDocument();
    expect(screen.getByRole("link", { name: /তথ্য \+/ })).toHaveAttribute("href", "/info");
  });

  it("offline, a pending record shows ফোনে আছে and ছবি পাঠানো বাকি", async () => {
    await queueEntry("CASH_IN", "BKASH", 10000, { phone: "01722222222", info: { phone: "01722222222", name: "করিম", address: "", remarks: "" } });
    await queuePhotos("01722222222", [{ kind: "nid", blob: new Blob(["x"], { type: "image/jpeg" }) }]);
    render(<TothyList />);
    expect(await screen.findByText("করিম")).toBeInTheDocument();
    expect(screen.getByText("ফোনে আছে")).toBeInTheDocument();
    expect(screen.getByText("ছবি পাঠানো বাকি")).toBeInTheDocument();
  });

  it("staff open a record: a count and the owner-only note, and no photo request", async () => {
    Object.assign(state, { online: true, role: "employee" });
    // Even if a server sent photo ids to staff, the app must not fetch them.
    const urls = stubFetch([{ id: "11111111-2222-4333-8444-555555555555", kind: "nid" }]);
    render(<TothyList />);
    fireEvent.click(await screen.findByText("রহিম"));
    expect(await screen.findByText("ছবি ১ টি · শুধু মালিক দেখতে পারেন")).toBeInTheDocument();
    expect(screen.getAllByText("বাতিল").length).toBeGreaterThan(0);
    expect(urls.some((u) => u.startsWith("/api/photos/"))).toBe(false);
  });

  it("the owner opens a record and sees its photo", async () => {
    Object.assign(state, { online: true, role: "admin" });
    stubFetch([{ id: "11111111-2222-4333-8444-555555555555", kind: "nid" }]);
    render(<TothyList />);
    fireEvent.click(await screen.findByText("রহিম"));
    await waitFor(() => expect(screen.getByRole("img", { name: "এনআইডি" })).toBeInTheDocument());
  });
});
