// A pocket's name in the reader's language (ADR-0026); the stored Bangla name is the fallback.
import { seedPockets } from './db';
import { currentLang, tx } from '@/i18n/current';
import { pocketName } from '@/i18n/formats';

export function pocketLabel(id: string) {
  const seed = seedPockets.find((pocket) => pocket.id === id);
  return seed ? pocketName(currentLang(), id, seed.name_bn) : tx('home.011');
}
