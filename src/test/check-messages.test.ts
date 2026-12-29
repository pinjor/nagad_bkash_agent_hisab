import { describe, expect, it } from "vitest";
// @ts-expect-error plain ESM script without types
import { banglaIn, checkList } from "../../scripts/check-messages.mjs";

describe("the message-list check (ADR-0026)", () => {
  it("passes a good list", () => {
    expect(checkList({ _about: "x", "a.b": { bn: "হোম {name}", en: "Home {name}" }, "a.c": { bn: "{count}টি", en: { one: "{count} item", other: "{count} items" } } })).toEqual([]);
  });
  it("reports a key without English", () => {
    expect(checkList({ "a.b": { bn: "হোম" } }).join()).toContain("a.b");
  });
  it("reports different placeholders", () => {
    expect(checkList({ "a.b": { bn: "{name}", en: "{nam}" } }).join()).toContain("a.b");
  });
  it("reports a plural without other", () => {
    expect(checkList({ "a.b": { bn: "{count}", en: { one: "{count} x" } } }).join()).toContain("a.b");
  });
  it("finds Bangla in string literals, not in comments", () => {
    expect(banglaIn("const a = 'হোম';\n// হোম in a comment\n/// হোম doc\n * হোম block")).toEqual([1]);
    expect(banglaIn('x = "ঠিক আছে"; y = `নাম ${a}`')).toEqual([1]);
    expect(banglaIn("const a = 'home';")).toEqual([]);
  });
});

describe("generated copies", () => {
  it("count as current whatever the line endings (git autocrlf on Windows)", async () => {
    // @ts-expect-error plain ESM script without types
    const { sameText } = await import("../../scripts/check-messages.mjs");
    expect(sameText("a\r\nb\r\n", "a\nb\n")).toBe(true);
    expect(sameText("a\nb\n", "a\nc\n")).toBe(false);
  });
});

describe("old Bangla-only formats (ADR-0026)", () => {
  it("are found once a file leaves the allow-list", async () => {
    // @ts-expect-error plain ESM script without types
    const { oldFormatsIn } = await import("../../scripts/check-messages.mjs");
    expect(oldFormatsIn("x = new Date(a).toLocaleString('bn-BD', o);")).toEqual([1]);
    expect(oldFormatsIn("a\ny = pocket.name_bn;")).toEqual([2]);
    expect(oldFormatsIn("Text(bnStamp(at))\nbnDayTitle(d)\np.nameBn")).toEqual([1, 2, 3]);
    expect(oldFormatsIn("formatDate(lang, at, 'stamp'); pocketName(lang, p.id, p.nameBnx)")).toEqual([]);
    expect(oldFormatsIn("// bnStamp( in a comment")).toEqual([]);
  });

  it("allow the stored pocket name when it is handed to pocketName()", async () => {
    // @ts-expect-error plain ESM script without types
    const { oldFormatsIn } = await import("../../scripts/check-messages.mjs");
    expect(oldFormatsIn("Text(pocketName(currentLang, p.id, p.nameBn))\n{pocketName(currentLang(), item.id, item.name_bn)}")).toEqual([]);
    expect(oldFormatsIn("a = p.name_bn + pocketName(lang, p.id, p.name_bn)")).toEqual([1]);
  });
});

describe("English still to write", () => {
  it("is reported", async () => {
    // @ts-expect-error plain ESM script without types
    const { checkList: check } = await import("../../scripts/check-messages.mjs");
    expect(check({ "a.b": { bn: "হোম", en: "⟦TODO⟧" } }).join()).toContain("a.b");
  });
});

describe("what counts as Bangla text", () => {
  it("letters, not the taka sign or a digit table", async () => {
    // @ts-expect-error plain ESM script without types
    const { banglaIn: find } = await import("../../scripts/check-messages.mjs");
    expect(find("const a = `৳ ${n}`;\nconst d = '০১২৩৪৫৬৭৮৯';")).toEqual([]);
    expect(find("const e = 'ফোন নম্বর ১১ সংখ্যা';")).toEqual([1]);
  });
});

describe("the Bangla allow-list (ADR-0026)", () => {
  it("keeps only permanent entries, each with its reason", async () => {
    // @ts-expect-error plain ESM script without types
    const { allowProblems } = await import("../../scripts/check-messages.mjs");
    expect(allowProblems({ "a.dart": "pocket names as stored in the database" })).toEqual([]);
    expect(allowProblems({ "a.dart": "kept for files not moved yet" })).toEqual(["scripts/bangla-allow.json: a.dart is not a permanent entry (its reason says not moved yet)"]);
    expect(allowProblems({ "b.ts": "  " })).toEqual(["scripts/bangla-allow.json: b.ts has no reason"]);
  });
});
