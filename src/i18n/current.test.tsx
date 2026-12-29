import { render, screen } from "@testing-library/react";
import { afterEach, describe, expect, it } from "vitest";
import { LangRoot, currentLang, setCurrentLang, tx } from "@/i18n/current";

// The current person's language for every screen (ADR-0026).
afterEach(() => setCurrentLang("bn"));

function Probe() { return <p>{tx("nav.home")}</p>; }

describe("the current language", () => {
  it("is Bangla until set", () => {
    expect(currentLang()).toBe("bn");
    expect(tx("nav.home")).toBe("হোম");
  });

  it("tx follows it, numbers included", () => {
    setCurrentLang("en");
    expect(tx("people.entries", { count: 2 })).toBe("2 entries");
    setCurrentLang("bn");
    expect(tx("people.entries", { count: 2 })).toBe("২টি এন্ট্রি");
  });

  it("LangRoot re-renders every screen below it when the language changes, even ones that never ask", () => {
    const { rerender } = render(<LangRoot lang="bn"><Probe /></LangRoot>);
    expect(screen.getByText("হোম")).toBeTruthy();
    rerender(<LangRoot lang="en"><Probe /></LangRoot>);
    expect(screen.getByText("Home")).toBeTruthy();
    rerender(<LangRoot lang="bn-en"><Probe /></LangRoot>);
    expect(screen.getByText("হোম")).toBeTruthy();
  });
});
