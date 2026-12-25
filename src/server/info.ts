import type { SessionUser } from "./auth";
import { db } from "./db";
import { validPhone } from "./policy";
import { canSeePhotos, dhakaToday, infoRange } from "./photos";

// তথ্য records list and customer lookup (BR-36, ADR-0013).

type InfoRow = { txn_id: string; date: string; created_at: Date; txn_type: string; amount_paisa: string | number; status: string; pocket_id: string | null; phone: string; name: string; address: string; remarks: string; writer: string; photo_count: number };
type LatestRow = { name: string; address: string };
type PhotoRow = { id: string; kind: string; created_at: Date };

export async function listInfo(actor: SessionUser, params: { from?: string | null; to?: string | null; q?: string | null }) {
  const { from, to } = infoRange({ from: params.from ?? null, to: params.to ?? null, today: dhakaToday() });
  const q = String(params.q ?? "").trim().slice(0, 80);
  const digits = q.replace(/[০-৯]/g, (d) => String("০১২৩৪৫৬৭৮৯".indexOf(d))).replace(/\D/g, "");
  const like = `%${q.replace(/[\\%_]/g, (c) => `\\${c}`)}%`;
  const sql = await db();
  const rows = await sql<InfoRow[]>`
    select i.txn_id, t.date::text as date, t.created_at, t.txn_type, t.amount_paisa, t.status,
      (select l.pocket_id from txn_legs l where l.txn_id = t.id limit 1) as pocket_id,
      i.phone, i.name, i.address, i.remarks, coalesce(u.name, '') as writer,
      (select count(*)::int from customer_photos p where p.shop_id = i.shop_id and p.phone = i.phone and p.deleted_at is null) as photo_count
    from txn_info i
    join transactions t on t.id = i.txn_id and t.shop_id = i.shop_id
    left join users u on u.id = t.created_by
    where i.shop_id = ${actor.shop_id}
      and t.date between ${from}::date and ${to}::date
      and (${q} = '' or i.name ilike ${like} or (${digits} <> '' and i.phone like ${`%${digits}%`}))
    order by t.created_at desc
    limit 300`;
  return {
    from,
    to,
    records: rows.map((r) => ({
      txn_id: String(r.txn_id),
      date: String(r.date),
      created_at: new Date(r.created_at).getTime(),
      txn_type: String(r.txn_type),
      amount_paisa: Number(r.amount_paisa),
      pocket_id: String(r.pocket_id ?? ""),
      status: String(r.status),
      phone: String(r.phone),
      name: String(r.name),
      address: String(r.address),
      remarks: String(r.remarks),
      writer: String(r.writer),
      photo_count: Number(r.photo_count),
    })),
  };
}

export async function customerByPhone(actor: SessionUser, raw: string) {
  const phone = validPhone(decodeURIComponent(raw));
  if (!phone) return { found: false };
  const sql = await db();
  const [latest] = await sql<LatestRow[]>`select name, address from txn_info where shop_id = ${actor.shop_id} and phone = ${phone} order by created_at desc limit 1`;
  const photos = await sql<PhotoRow[]>`select id, kind, created_at from customer_photos where shop_id = ${actor.shop_id} and phone = ${phone} and deleted_at is null order by created_at`;
  if (!latest && !photos.length) return { found: false };
  return {
    found: true,
    phone,
    name: String(latest?.name ?? ""),
    address: String(latest?.address ?? ""),
    photo_count: photos.length,
    photos: canSeePhotos(actor.role)
      ? photos.map((p) => ({ id: String(p.id), kind: String(p.kind), created_at: new Date(p.created_at).getTime() }))
      : [],
  };
}
