import { beforeEach, describe, expect, it, vi } from "vitest";
import type { SessionUser } from "./auth";

// ভাষা on the account (ADR-0026). A stand-in for postgres.js: records each query and answers from a queue.
const state = vi.hoisted(() => ({ queries: [] as { text: string; values: unknown[] }[], answers: [] as unknown[][] }));
vi.mock("./db", () => {
  const sql = (strings: TemplateStringsArray, ...values: unknown[]) => {
    state.queries.push({ text: strings.join("?").replace(/\s+/g, " ").trim(), values });
    return Promise.resolve(state.answers.shift() ?? []);
  };
  return { db: async () => sql };
});
vi.mock("./auth", async (real) => ({ ...(await real<typeof import("./auth")>()), checkPin: () => true, createSession: async () => "token" }));

import { login, ownProfile, setOwnLang } from "./ledger";

const ID = "6f1c2d3e-4b5a-4c6d-8e7f-0a1b2c3d4e5f";
const staff: SessionUser = { id: "e1", shop_id: "s1", name: "রহিম", phone: "01722222222", role: "employee", shop_name: "দোকান" };
const loginRow = { id: ID, shop_id: "s1", name: "রহিম", role: "employee", pin_hash: "h", pin_salt: "s", shop_name: "দোকান" };

beforeEach(() => { state.queries = []; state.answers = []; });

describe("POST /api/me/lang", () => {
  it.each(["bn", "bn-en", "en"])("any role saves %s on their own row only", async (lang) => {
    expect(await setOwnLang(staff, lang)).toEqual({ lang });
    expect(state.queries).toHaveLength(1);
    expect(state.queries[0]!.text).toBe("update users set lang = ? where id = ? and shop_id = ? and active");
    expect(state.queries[0]!.values).toEqual([lang, "e1", "s1"]);
  });

  it.each([["fr"], [""], [5], [undefined], [null], ["EN"]])("%s is bad_lang and writes nothing", async (lang) => {
    await expect(setOwnLang(staff, lang as never)).rejects.toThrow("bad_lang");
    expect(state.queries).toEqual([]);
  });
});

describe("lang on /api/me and login", () => {
  it("/api/me says the saved language, or null when never chosen", async () => {
    state.answers = [[{ pin_note: "1234", lang: "en" }]];
    expect((await ownProfile(staff)).lang).toBe("en");
    state.answers = [[{ pin_note: "1234", lang: null }]];
    expect((await ownProfile(staff)).lang).toBeNull();
  });

  it("login returns the saved language, or null", async () => {
    state.answers = [[{ ...loginRow, lang: "bn-en" }]];
    expect((await login({ user_id: ID, pin: "1234" })).lang).toBe("bn-en");
    state.answers = [[{ ...loginRow, lang: null }]];
    expect((await login({ user_id: ID, pin: "1234" })).lang).toBeNull();
  });
});
