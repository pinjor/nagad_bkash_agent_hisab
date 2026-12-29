import type { PhotoKind } from '../foundations/db';
import { phoneDigits, phoneOk } from '../foundations/money';

import { tx } from '@/i18n/current';
// তথ্য (BR-36) rules shared by the entry form and its section.

export interface TothyPhoto { kind: PhotoKind; blob: Blob; url: string }
export interface TothyValue { open: boolean; phone: string; name: string; address: string; remarks: string; photos: TothyPhoto[] }
export const MAX_PHOTOS = 6;
export const kindLabel: Record<PhotoKind, string> = { get nid() { return tx('entry.021'); }, get photo() { return tx('entry.012'); }, get birth() { return tx('entry.022'); }, get other() { return tx('entry.023'); } };

export const emptyTothy = (open = false): TothyValue => ({ open, phone: '', name: '', address: '', remarks: '', photos: [] });

/** PHARMA and MOBILE entries store no phone (BR-14), so the তথ্য section asks for its own. */
export const ownPhone = (pocket: string) => pocket === 'PHARMA' || pocket === 'MOBILE';
export const tothyPhone = (v: TothyValue, pocket: string, entryPhone: string) => phoneDigits(ownPhone(pocket) ? v.phone : entryPhone);

export function tothyError(v: TothyValue, pocket: string): string | null {
  if (!v.open) return null;
  if (ownPhone(pocket) && !phoneOk(v.phone)) return tx('core.015');
  if (!v.name.trim()) return tx('entry.024');
  if (v.photos.length > MAX_PHOTOS) return tx('entry.025');
  return null;
}
