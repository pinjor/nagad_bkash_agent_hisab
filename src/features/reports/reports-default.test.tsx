import "fake-indexeddb/auto";
import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { Reports } from "@/features/reports/Reports";

const state = { settings: { digits: "bn" }, online: true, role: "admin", syncNow: async () => {} };
vi.mock("@/features/foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Provider", () => ({ useHisab: () => state }));
vi.mock("../foundations/Shell", () => ({ usePageBack: () => {}, usePageTitle: () => {} }));
vi.mock("@tanstack/react-router", () => ({ useNavigate: () => () => {} }));

function stubFetch() {
  const urls: string[] = [];
  vi.stubGlobal("fetch", vi.fn(async (url: string) => {
    urls.push(url);
    return new Response(JSON.stringify({ days: [] }), { status: 200 });
  }));
  return urls;
}
const ranges = (urls: string[]) => urls.filter((u) => u.startsWith("/api/reports/days")).map((u) => new URLSearchParams(u.split("?")[1]).get("range"));

beforeEach(async () => {
  await db.session.put({ id: "main", token: "tok", role: "admin", user_id: crypto.randomUUID(), shop_id: crypto.randomUUID(), name: "মালিক", shop_name: "দোকান", pending: false, device_id: "phone" });
});
afterEach(() => vi.unstubAllGlobals());

describe("রিপোর্ট default range (ADR-0015)", () => {
  it("opens on আজ, and a bad or missing range link does too", async () => {
    const urls = stubFetch();
    render(<Reports initial={{ pocket: "", kind: "", range: "" }} />);
    await waitFor(() => expect(ranges(urls)).toEqual(["today"]));
    fireEvent.click(screen.getByRole("button", { name: /ফিল্টার/ }));
    expect(screen.getByRole("button", { name: "আজ" })).toHaveAttribute("aria-pressed", "true");
    expect(screen.queryByRole("button", { name: "সব মুছুন" })).toBeNull();
  });

  it("a link with range=7 still opens on ৭ দিন, and সব মুছুন goes back to আজ", async () => {
    const urls = stubFetch();
    render(<Reports initial={{ pocket: "", kind: "", range: "7" }} />);
    await waitFor(() => expect(ranges(urls)).toEqual(["7"]));
    fireEvent.click(screen.getByRole("button", { name: /ফিল্টার/ }));
    fireEvent.click(screen.getByRole("button", { name: "সব মুছুন" }));
    await waitFor(() => expect(ranges(urls).at(-1)).toBe("today"));
  });
});
