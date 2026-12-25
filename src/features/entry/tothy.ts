import type { PhotoKind } from '../foundations/db';
import { phoneDigits, phoneOk } from '../foundations/money';

// তথ্য (BR-36) rules shared by the entry form and its section.

export interface TothyPhoto { kind: PhotoKind; blob: Blob; url: string }
export interface TothyValue { open: boolean; phone: string; name: string; address: string; remarks: string; photos: TothyPhoto[] }
export const MAX_PHOTOS = 6;
export const kindLabel: Record<PhotoKind, string> = { nid: 'এনআইডি', photo: 'ছবি', birth: 'জন্ম সনদ', other: 'অন্যান্য' };

export const emptyTothy = (open = false): TothyValue => ({ open, phone: '', name: '', address: '', remarks: '', photos: [] });

/** PHARMA and MOBILE entries store no phone (BR-14), so the তথ্য section asks for its own. */
export const ownPhone = (pocket: string) => pocket === 'PHARMA' || pocket === 'MOBILE';
export const tothyPhone = (v: TothyValue, pocket: string, entryPhone: string) => phoneDigits(ownPhone(pocket) ? v.phone : entryPhone);

export function tothyError(v: TothyValue, pocket: string): string | null {
  if (!v.open) return null;
  if (ownPhone(pocket) && !phoneOk(v.phone)) return 'ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে';
  if (!v.name.trim()) return 'নাম লিখুন';
  if (v.photos.length > MAX_PHOTOS) return 'ছবি ৬টির বেশি না';
  return null;
}
