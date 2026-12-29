// @vitest-environment node
// Dark mode (ADR-0025): every colour is a token with a light and a dark value, and the pairs people read stay readable.
import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const css = readFileSync("src/styles.css", "utf8");
const TOKEN_BLOCK = /(?:^|\n)\s*(:root|\.dark)\s*\{([^}]*)\}/g;

function tokens(which: ":root" | ".dark") {
  const out: Record<string, string> = {};
  for (const match of css.matchAll(TOKEN_BLOCK)) {
    if (match[1] !== which) continue;
    for (const decl of (match[2] ?? "").split(";")) {
      const at = decl.indexOf(":");
      const name = decl.slice(0, at).trim();
      if (name.startsWith("--")) out[name] = decl.slice(at + 1).trim();
    }
  }
  return out;
}
const light = tokens(":root");
const dark = { ...light, ...tokens(".dark") };

function resolve(set: Record<string, string>, name: string, depth = 0): string {
  const value = set[name];
  if (value === undefined) throw new Error(`missing token ${name}`);
  const ref = value.match(/^var\((--[\w-]+)\)$/);
  return ref && depth < 8 ? resolve(set, ref[1]!, depth + 1) : value;
}

/** Relative luminance (WCAG) of a hex or oklch() colour; alpha is ignored. */
function luminance(value: string): number {
  const linear = (c: number) => (c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);
  let rgb: [number, number, number];
  const hex = value.match(/^#([0-9a-f]{3}|[0-9a-f]{6})$/i);
  if (hex) {
    const h = hex[1]!.length === 3 ? [...hex[1]!].map((c) => c + c).join("") : hex[1]!;
    rgb = [0, 2, 4].map((i) => linear(parseInt(h.slice(i, i + 2), 16) / 255)) as [number, number, number];
  } else if (value === "white") {
    rgb = [1, 1, 1];
  } else {
    const m = value.match(/^oklch\(\s*([\d.]+)(%?)\s+([\d.]+)\s+([\d.]+)/);
    if (!m) throw new Error(`not a colour: ${value}`);
    const L = Number(m[1]) / (m[2] ? 100 : 1), C = Number(m[3]), H = (Number(m[4]) * Math.PI) / 180;
    const a = C * Math.cos(H), b = C * Math.sin(H);
    const l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3;
    const mm = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3;
    const s = (L - 0.0894841775 * a - 1.291485548 * b) ** 3;
    rgb = [
      4.0767416621 * l - 3.3077115913 * mm + 0.2309699292 * s,
      -1.2684380046 * l + 2.6097574011 * mm - 0.3413193965 * s,
      -0.0041960863 * l - 0.7034186147 * mm + 1.707614701 * s,
    ].map((c) => Math.min(1, Math.max(0, c))) as [number, number, number];
  }
  return 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2];
}
const contrast = (set: Record<string, string>, fg: string, bg: string) => {
  const [a, b] = [luminance(resolve(set, fg)), luminance(resolve(set, bg))];
  return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
};

const WALLETS = ["--cash", "--bkash", "--nagad", "--rocket", "--flexi", "--pharma", "--pharmacy", "--phone"];
const BODY: [string, string][] = [
  ["--foreground", "--background"], ["--card-foreground", "--card"], ["--muted-foreground", "--card"],
  ["--primary", "--card"], ["--primary-foreground", "--primary"], ["--on-strong", "--primary"],
  ["--banner-foreground", "--banner"], ["--on-ink", "--banner"], ["--destructive", "--card"],
];
const LARGE: [string, string][] = [
  ...WALLETS.flatMap((w): [string, string][] => [[w, "--card"], ["--on-strong", w]]),
  ["--money-out", "--card"], ["--on-strong", "--money-out"], ["--money-in", "--card"],
];

describe.each([["light", light], ["dark", dark]] as const)("%s palette", (_, set) => {
  it.each(BODY)("%s on %s is at least 4.5:1", (fg, bg) => {
    expect(contrast(set, fg, bg)).toBeGreaterThanOrEqual(4.5);
  });
  it.each(LARGE)("%s on %s is at least 3:1", (fg, bg) => {
    expect(contrast(set, fg, bg)).toBeGreaterThanOrEqual(3);
  });
});

describe("tokens", () => {
  it("every token has a dark value, and the dark block sets color-scheme", () => {
    const own = tokens(".dark");
    const missing = Object.keys(light).filter((name) => !(name in own) && !/^--(radius|chart-|sidebar)/.test(name));
    expect(missing).toEqual([]);
    expect(css).toMatch(/\.dark\s*\{[^}]*color-scheme:\s*dark/);
    expect(own["--logo-chip"]).toBeTruthy();
  });

  it("no fixed colour is left outside the token blocks", () => {
    const outside = css.replace(TOKEN_BLOCK, "\n").replace(/@theme inline\s*\{[^}]*\}/, "").replace(/\/\*[\s\S]*?\*\//g, "");
    const found = outside.match(/#[0-9a-f]{3,8}\b|rgba?\(|oklch\(|\b(?:white|black)\b(?!-)/gi) ?? [];
    expect(found).toEqual([]);
  });
});
