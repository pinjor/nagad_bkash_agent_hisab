import type { SessionUser } from "./auth";
import { db } from "./db";
import { validPhone, type Role } from "./policy";

// তথ্য photos (BR-36, ADR-0013): binary, keyed by the customer's phone, stored in Postgres bytea.

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
export const PHOTO_KINDS = ["nid", "photo", "birth", "other"] as const;
export const PHOTO_TYPES = ["image/jpeg", "image/png", "image/webp"] as const;
export const PHOTO_MAX_BYTES = 2_000_000;

export function checkPhoto(input: { id: string; phone: string; kind: string; contentType: string; size: number }): { ok: true; phone: string } | { ok: false; error: "bad_photo" } {
  const phone = validPhone(input.phone);
  const type = String(input.contentType ?? "").split(";")[0]!.trim().toLowerCase();
  const fine = UUID.test(String(input.id ?? ""))
    && !!phone
    && (PHOTO_KINDS as readonly string[]).includes(input.kind)
    && (PHOTO_TYPES as readonly string[]).includes(type)
    && Number.isInteger(input.size) && input.size > 0 && input.size <= PHOTO_MAX_BYTES;
  return fine ? { ok: true, phone } : { ok: false, error: "bad_photo" };
}

/** Only the owner sees or deletes photos; staff see a count (BR-36). */
export function canSeePhotos(role: Role) {
  return role === "admin";
}

const DAY = /^\d{4}-\d{2}-\d{2}$/;
function shift(day: string, days: number) {
  const d = new Date(`${day}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}

/** The তথ্য list window: the given days, or the last 30 days ending today (Asia/Dhaka). */
export function infoRange(params: { from?: string | null; to?: string | null; today: string }) {
  const ok = (v?: string | null) => !!v && DAY.test(v) && !Number.isNaN(Date.parse(`${v}T00:00:00Z`));
  if (!ok(params.from) || !ok(params.to)) return { from: shift(params.today, -29), to: params.today };
  const [from, to] = [params.from!, params.to!].sort();
  return { from: from!, to: to! };
}

export function dhakaToday(now = new Date()) {
  return new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Dhaka" }).format(now);
}

export async function putPhoto(actor: SessionUser, meta: { id: string; phone: string; kind: string; contentType: string }, bytes: Uint8Array) {
  const checked = checkPhoto({ ...meta, size: bytes.byteLength });
  if (!checked.ok) throw new Error("bad_photo");
  const sql = await db();
  const type = meta.contentType.split(";")[0]!.trim().toLowerCase();
  await sql`insert into customer_photos (id, shop_id, phone, kind, content_type, size_bytes, data, created_at, created_by)
    values (${meta.id}, ${actor.shop_id}, ${checked.phone}, ${meta.kind}, ${type}, ${bytes.byteLength}, ${Buffer.from(bytes)}, now(), ${actor.id})
    on conflict (id) do nothing`;
  return { ok: true, id: meta.id };
}

export async function getPhoto(actor: SessionUser, id: string) {
  if (!canSeePhotos(actor.role)) throw new Error("forbidden");
  if (!UUID.test(id)) return null;
  const sql = await db();
  const rows = await sql<{ content_type: string; data: Uint8Array }[]>`select content_type, data from customer_photos where id = ${id} and shop_id = ${actor.shop_id} and deleted_at is null`;
  const row = rows[0];
  return row ? { contentType: String(row.content_type), data: row.data } : null;
}

export async function deletePhoto(actor: SessionUser, id: string) {
  if (!canSeePhotos(actor.role)) throw new Error("forbidden");
  if (!UUID.test(id)) throw new Error("bad_photo");
  const sql = await db();
  await sql`update customer_photos set deleted_at = now(), deleted_by = ${actor.id} where id = ${id} and shop_id = ${actor.shop_id} and deleted_at is null`;
  return { ok: true };
}
