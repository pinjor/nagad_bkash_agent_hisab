import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { describe, expect, it } from "vitest";
import { dayTitle, formatDate, pocketName, storedText, type DateStyle } from "@/i18n/formats";
import type { Lang } from "@/i18n/text";

// Dates, pocket names and stored system text in each language (ADR-0026). Bangla outputs are the web's own
// toLocale*('bn-BD') output; HISAB360 runs the same cases.
const f = JSON.parse(readFileSync(resolve(__dirname, "../../docs/reference/fixtures/parity-cases.json"), "utf8")) as {
  formatDate: { lang: Lang; at: string; style: DateStyle; out: string }[];
  dayTitle: { lang: Lang; ymd: string; today: string; out: string }[];
  pocketName: { lang: Lang; id: string; stored: string; out: string }[];
  storedText: { lang: Lang; value: string; out: string }[];
};

describe("formats (fixture)", () => {
  it.each(f.formatDate)("formatDate $lang $at $style → $out", (c) => expect(formatDate(c.lang, c.at, c.style)).toBe(c.out));
  it.each(f.dayTitle)("dayTitle $lang $ymd (today $today) → $out", (c) => expect(dayTitle(c.lang, c.ymd, c.today)).toBe(c.out));
  it.each(f.pocketName)("pocketName $lang $id → $out", (c) => expect(pocketName(c.lang, c.id, c.stored)).toBe(c.out));
  it.each(f.storedText)("storedText $lang $value → $out", (c) => expect(storedText(c.lang, c.value)).toBe(c.out));
});

describe("formatDate takes epoch ms too", () => {
  it("as the তথ্য list passes it", () => {
    expect(formatDate("en", Date.parse("2026-12-24T09:40:00Z"), "stamp")).toBe("24 Dec, 3:40 PM");
  });
});
