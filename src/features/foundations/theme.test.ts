import { afterEach, describe, expect, it, vi } from "vitest";
import { applyTheme, bootTheme, BOOT_SCRIPT, resolveTheme, THEME_KEY, watchSystemTheme } from "@/features/foundations/theme";

// থিম: সিস্টেম / লাইট / ডার্ক, saved per phone (ADR-0025).
const html = () => document.documentElement;
function media(dark: boolean) {
  const listeners: ((event: { matches: boolean }) => void)[] = [];
  const query = { matches: dark, addEventListener: (_: string, fn: (event: { matches: boolean }) => void) => listeners.push(fn), removeEventListener: (_: string, fn: (event: { matches: boolean }) => void) => listeners.splice(listeners.indexOf(fn), 1) };
  vi.stubGlobal("matchMedia", vi.fn(() => query));
  return { flip: (next: boolean) => { query.matches = next; for (const fn of [...listeners]) fn({ matches: next }); }, listeners };
}
afterEach(() => { vi.unstubAllGlobals(); localStorage.clear(); html().classList.remove("dark"); html().style.colorScheme = ""; });

describe("theme rules", () => {
  it("resolveTheme: light by default; system follows the phone", () => {
    expect(resolveTheme(undefined, true)).toBe("light");
    expect(resolveTheme("light", true)).toBe("light");
    expect(resolveTheme("system", true)).toBe("dark");
    expect(resolveTheme("system", false)).toBe("light");
    expect(resolveTheme("dark", false)).toBe("dark");
  });

  it("bootTheme reads the stored choice; anything unknown is light", () => {
    expect(bootTheme(null, true)).toBe("light");
    expect(bootTheme("dark", false)).toBe("dark");
    expect(bootTheme("system", true)).toBe("dark");
    expect(bootTheme("nonsense", true)).toBe("light");
  });

  it("applyTheme sets and clears the dark class, color-scheme and theme-color", () => {
    const meta = document.createElement("meta");
    meta.name = "theme-color"; meta.content = "#14532d";
    document.head.append(meta);
    applyTheme("dark");
    expect(html().classList.contains("dark")).toBe(true);
    expect(html().style.colorScheme).toBe("dark");
    expect(meta.content).not.toBe("#14532d");
    applyTheme("light");
    expect(html().classList.contains("dark")).toBe(false);
    expect(html().style.colorScheme).toBe("light");
    expect(meta.content).toBe("#14532d");
    meta.remove();
  });

  it("the inline boot script follows bootTheme before the app loads", () => {
    media(true);
    localStorage.setItem(THEME_KEY, "system");
    new Function(BOOT_SCRIPT)();
    expect(html().classList.contains("dark")).toBe(true);
    html().classList.remove("dark");
    localStorage.setItem(THEME_KEY, "light");
    new Function(BOOT_SCRIPT)();
    expect(html().classList.contains("dark")).toBe(false);
  });

  it("watchSystemTheme reports the phone flipping, and stops when asked", () => {
    const phone = media(false);
    const seen: boolean[] = [];
    const stop = watchSystemTheme((dark) => seen.push(dark));
    phone.flip(true);
    stop();
    phone.flip(false);
    expect(seen).toEqual([true]);
    expect(phone.listeners).toHaveLength(0);
  });
});
