// The current person's language, for every screen and the plain functions they call (ADR-0026). The Provider sets
// it through <LangRoot>, which remounts the screens when it changes, so no screen is ever half-switched.
// Tests that render a screen without the Provider set it with setCurrentLang (and reset it after).
import { Fragment, type ReactNode } from 'react';
import { text, type Lang, type MessageKey } from './text';

let current: Lang = 'bn';
export const currentLang = () => current;
export function setCurrentLang(lang: Lang) { current = lang; }

/** The text for [key] in the current language. */
export const tx = (key: MessageKey, params?: Record<string, string | number>) => text(current, key, params);

export function LangRoot({ lang, children }: { lang: Lang; children: ReactNode }) {
  setCurrentLang(lang);
  return <Fragment key={lang}>{children}</Fragment>;
}
