import "@testing-library/jest-dom/vitest";

// Real-database tests (src/server/it) run in the node environment: no window there.
if (typeof window !== "undefined") {
Object.defineProperty(window, "scrollTo", {
  writable: true,
  value: () => {},
});

Object.defineProperty(window, "matchMedia", {
  writable: true,
  value: (query: string) => ({
    matches: false,
    media: query,
    onchange: null,
    addListener: () => {},
    removeListener: () => {},
    addEventListener: () => {},
    removeEventListener: () => {},
    dispatchEvent: () => {},
  }),
});
}

// Node 26 has its own global localStorage, undefined without --localstorage-file, which hides jsdom's.
if (typeof window !== "undefined" && !globalThis.localStorage) {
  const data = new Map<string, string>();
  Object.defineProperty(globalThis, "localStorage", {
    configurable: true,
    value: {
      getItem: (key: string) => data.get(key) ?? null,
      setItem: (key: string, value: string) => { data.set(key, String(value)); },
      removeItem: (key: string) => { data.delete(key); },
      clear: () => data.clear(),
      key: (index: number) => [...data.keys()][index] ?? null,
      get length() { return data.size; },
    },
  });
}
