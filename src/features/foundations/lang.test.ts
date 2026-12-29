import "fake-indexeddb/auto";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { db } from "@/features/foundations/db";
import { adoptLang, chooseLang, dropPendingLang, htmlLang, pushLang } from "@/features/foundations/lang";
import { refreshRole, signOut, syncPending } from "@/features/foundations/sync";
import { langOf } from "@/i18n/text";

// ভাষা per person (ADR-0026): applied at once, sent to the account, kept pending while offline.
const session = { id: "main" as const, token: "tok", role: "employee" as const, user_id: "u1", shop_id: "s1", name: "রহিম", shop_name: "দোকান", pending: false, device_id: "phone" };
let sent: string[] = [];
let online = true;
let me: Record<string, unknown> = { role: "employee" };

beforeEach(async () => {
  sent = []; online = true; me = { role: "employee" };
  await db.settings.put({ id: "main", shop_name: "দোকান", owner_name: "", digits: "bn", configured: true, privacy_default: false, voice_on: false, updated_at: 1, failed_attempts: 0, blocked_until: 0 });
  await db.session.put(session);
  vi.stubGlobal("fetch", vi.fn(async (path: string, init?: RequestInit) => {
    if (!online) throw new TypeError("offline");
    if (path === "/api/me/lang") { const { lang } = JSON.parse(String(init?.body)); sent.push(lang); return Response.json({ lang }); }
    if (path === "/api/me") return Response.json(me);
    return Response.json({});
  }));
});
afterEach(() => vi.unstubAllGlobals());
const settings = async () => (await db.settings.get("main"))!;

describe("ভাষা per person", () => {
  it("chooseLang applies at once and sends", async () => {
    await chooseLang("en");
    const s = await settings();
    expect([s.lang, s.digits]).toEqual(["en", "en"]);
    await vi.waitFor(async () => expect((await settings()).lang_pending).toBe(false));
    expect(sent).toEqual(["en"]);
  });

  it("offline keeps it pending; the next syncPending sends it", async () => {
    online = false;
    await chooseLang("bn-en");
    await pushLang();
    expect((await settings()).lang_pending).toBe(true);
    expect(sent).toEqual([]);
    online = true;
    await syncPending();
    expect(sent).toEqual(["bn-en"]);
    expect((await settings()).lang_pending).toBe(false);
  });

  it("the latest of two offline choices is sent", async () => {
    online = false;
    await chooseLang("en");
    await chooseLang("bn-en");
    online = true;
    await syncPending();
    expect(sent).toEqual(["bn-en"]);
    expect((await settings()).digits).toBe("en");
  });

  it("a pending choice survives a refresh", async () => {
    online = false;
    await chooseLang("en");
    await pushLang();
    // The account still says bn (from /api/me or a login); while pending the phone's choice stays.
    await adoptLang("bn");
    const s = await settings();
    expect([s.lang, s.digits, s.lang_pending]).toEqual(["en", "en", true]);
  });

  it("refresh adopts the account's language when nothing is pending", async () => {
    me = { role: "employee", lang: "en" };
    await refreshRole();
    const s = await settings();
    expect([s.lang, s.digits]).toEqual(["en", "en"]);
  });

  it("a /api/me without lang (an older server) changes nothing", async () => {
    await db.settings.update("main", { lang: "en", digits: "en" });
    me = { role: "employee" };
    await refreshRole();
    expect((await settings()).lang).toBe("en");
  });

  it("a second account with no language does not inherit the first one's English", async () => {
    await chooseLang("en");
    await vi.waitFor(() => expect(sent).toEqual(["en"]));
    await adoptLang(null);
    const s = await settings();
    expect(s.lang).toBeUndefined();
    expect(langOf(s)).toBe("bn-en");
  });

  it("logout drops a pending language", async () => {
    online = false;
    await chooseLang("en");
    await signOut();
    online = true;
    await db.session.put({ ...session, user_id: "u2" });
    await syncPending();
    expect(sent).toEqual([]);
    expect((await settings()).lang_pending).toBe(false);
  });

  it("the login screen keeps the phone's last language", async () => {
    await chooseLang("en");
    await vi.waitFor(() => expect(sent).toEqual(["en"]));
    await signOut();
    expect((await settings()).lang).toBe("en");
  });

  it("<html lang> is en for English, else bn", () => {
    expect([htmlLang("en"), htmlLang("bn"), htmlLang("bn-en")]).toEqual(["en", "bn", "bn"]);
  });

  it("dropPendingLang keeps the choice on screen", async () => {
    online = false;
    await chooseLang("en");
    await dropPendingLang();
    const s = await settings();
    expect([s.lang, s.lang_pending]).toEqual(["en", false]);
  });
});
