// থিম: সিস্টেম / লাইট / ডার্ক, saved per phone (ADR-0025). The page turns dark with the `dark` class on <html>; every
// colour in styles.css has a light and a dark value. The choice is mirrored to localStorage so BOOT_SCRIPT can set the
// class before the first paint, before IndexedDB has been read.
export type ThemeChoice = 'system' | 'light' | 'dark';
export type ThemeMode = 'light' | 'dark';

export const THEME_KEY = 'hisab-theme';
const META = { light: '#14532d', dark: '#0f1914' } as const;
const QUERY = '(prefers-color-scheme: dark)';

/** Light unless ডার্ক is chosen, or সিস্টেম on a phone that is dark. */
export function resolveTheme(choice: ThemeChoice | undefined, prefersDark: boolean): ThemeMode {
  return choice === 'dark' || (choice === 'system' && prefersDark) ? 'dark' : 'light';
}

/** The same rule for a stored string, where anything unknown counts as light. */
export function bootTheme(stored: string | null, prefersDark: boolean): ThemeMode {
  return resolveTheme(stored === 'dark' || stored === 'system' ? stored : 'light', prefersDark);
}

export function prefersDark() {
  return typeof matchMedia === 'function' && matchMedia(QUERY).matches;
}

export function applyTheme(mode: ThemeMode, doc: Document = document) {
  const root = doc.documentElement;
  root.classList.toggle('dark', mode === 'dark');
  root.style.colorScheme = mode;
  doc.querySelector('meta[name="theme-color"]')?.setAttribute('content', META[mode]);
}

/** Saves the choice for the next first paint and applies it now. The caller saves it in settings too. */
export function chooseTheme(choice: ThemeChoice) {
  try { globalThis.localStorage?.setItem(THEME_KEY, choice); } catch { /* private mode: the class still changes */ }
  applyTheme(resolveTheme(choice, prefersDark()));
}

/** Calls [onChange] when the phone switches between light and dark; returns the unsubscribe. */
export function watchSystemTheme(onChange: (dark: boolean) => void) {
  if (typeof matchMedia !== 'function') return () => undefined;
  const query = matchMedia(QUERY);
  const listener = (event: { matches: boolean }) => onChange(event.matches);
  query.addEventListener('change', listener);
  return () => query.removeEventListener('change', listener);
}

/** Inlined in <head> (src/routes/__root.tsx): `bootTheme` without the app, so a dark choice never flashes white. */
export const BOOT_SCRIPT = `(function(){try{var s=localStorage.getItem('${THEME_KEY}');var d=typeof matchMedia==='function'&&matchMedia('${QUERY}').matches;var m=s==='dark'||(s==='system'&&d)?'dark':'light';var r=document.documentElement;r.classList.toggle('dark',m==='dark');r.style.colorScheme=m;}catch(e){}})()`;
