import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { describe, expect, it } from "vitest";
import { digitsOf, isLang, langOf, text, type Lang, type MessageKey } from "@/i18n/text";

// One message list for both clients (ADR-0026).
const fixture = JSON.parse(readFileSync(resolve(__dirname, "../../docs/reference/fixtures/parity-cases.json"), "utf8")) as {
  text: { lang: Lang; key: string; params?: Record<string, number | string>; out: string }[];
};

describe("text", () => {
  it.each(fixture.text)("$lang $key $params → $out (fixture)", (c) => {
    expect(text(c.lang, c.key as MessageKey, c.params)).toBe(c.out);
  });
  it("fills a text placeholder as given", () => {
    expect(text("en", "nav.home" as MessageKey, { name: "x" })).toBe("Home");
  });
});

describe("the language rules", () => {
  it("an account with no language follows the phone's digits", () => {
    expect(langOf({ digits: "en" })).toBe("bn-en");
    expect(langOf({ digits: "bn" })).toBe("bn");
    expect(langOf({})).toBe("bn");
    expect(langOf({ lang: null, digits: "en" })).toBe("bn-en");
  });
  it("a chosen language wins over the digits", () => {
    expect(langOf({ lang: "en", digits: "bn" })).toBe("en");
    expect(langOf({ lang: "bn", digits: "en" })).toBe("bn");
  });
  it("digits follow the language", () => {
    expect(digitsOf("bn")).toBe("bn");
    expect(digitsOf("bn-en")).toBe("en");
    expect(digitsOf("en")).toBe("en");
  });
  it("knows its codes", () => {
    expect(["bn", "bn-en", "en"].every(isLang)).toBe(true);
    expect([undefined, null, "fr", 5, "EN"].some(isLang)).toBe(false);
  });
});
