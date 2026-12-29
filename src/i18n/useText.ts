// The current person's language and texts, for screens (ADR-0026). Plain functions take the language instead.
import { useHisab } from '@/features/foundations/Provider';
import { langOf, text, type Lang, type MessageKey } from './text';

export function useText(): { lang: Lang; t: (key: MessageKey, params?: Record<string, string | number>) => string } {
  const { settings } = useHisab();
  const lang = langOf(settings ?? {});
  return { lang, t: (key, params) => text(lang, key, params) };
}
