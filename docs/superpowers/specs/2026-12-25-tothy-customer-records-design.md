# তথ্য (customer records): design

- **Date:** 2026-12-25 · **Status:** approved by the owner (2026-12-25) · **ADR:** 0013 (to write)
- **Scope:** backend, web app, HISAB360

## Intent

The Bangladesh government asks agent shops to keep a record of the people they transact with, so the shop can hand it over on request. The shop wants to record, for a customer transaction: name, phone, address, remarks, the amount, in or out, the pocket (bKash, Nagad, Rocket and the others), and one or more photos (NID, face photo, birth certificate).

**Owner's decision:** saving a তথ্য record **is** the নতুন হিসাব entry. The shop types everything once, and balances change exactly as for any entry.

## Goals
- Record তথ্য with a নতুন হিসাব entry, online or offline, on the web and in HISAB360.
- Photos: several per save, from the camera or gallery, each tagged with what it is.
- A searchable list of records with their photos, for showing to the government.
- Repeat customers: a known phone fills in the name and address and shows how many photos are already saved.

## Non-goals
- Export (CSV or PDF), a government portal, OCR of NID cards.
- Editing a saved record's text, or retention rules and auto-delete.
- Push notifications.
- The security fixes SR-01 (plain-text PINs) and SR-02 (no login rate limit). They are the owner's decision (ADR-0008). **Strongly recommended before real NID photos are collected**, because one guessed PIN would show every customer's NID.

## Anti-goals
- A second money path. A তথ্য record never moves money by itself; only its entry does.
- Photos reachable without login, from another shop, or by staff.
- Changes to how existing entries, loans, reports or sync behave for users who don't use তথ্য.

## Approaches considered
1. **A separate record beside the entry.** Simple, but the amount is typed twice and the two can disagree. Rejected by the owner.
2. **The record is the entry (chosen).** An optional তথ্য section on নতুন হিসাব; the record is saved in the same local transaction as the entry. One typing, and balances stay right.
3. **Customer profiles only, with no per-transaction record.** Less typing for regulars, but it loses what was declared at the time of each transaction. Rejected. Instead, photos and autofill hang off the phone (see the data model), which gives the same convenience.

## Rules (new BR-36, to add to business-rules.md)
- A তথ্য record belongs to exactly one entry, of type `CASH_IN`, `CASH_OUT` or `FLEXI` (the types নতুন হিসাব writes). It is saved in the same local transaction as the entry, and synced with it.
- **Fields:**
  - phone: required, valid by BR-30
  - name: required, trimmed, cut to 80 characters
  - address: optional, cut to 200 characters
  - remarks: optional, cut to 300 characters
- **Phone:** for pockets whose entry stores a phone, the record uses the entry's phone. For PHARMA and MOBILE (which store no phone, BR-14), the তথ্য section asks for its own phone. BR-14 itself doesn't change.
- **Photos:**
  - optional, at most 6 per save
  - each one has a kind: `nid` এনআইডি, `photo` ছবি, `birth` জন্ম সনদ, `other` অন্যান্য
  - each is at most 2,000,000 bytes after the client shrinks it to at most 1600 px on the long edge, JPEG quality about 80
  - types allowed: JPEG, PNG and WebP
  - photos belong to the **customer phone** in the shop, not to one entry, so a repeat customer's NID is taken once
- **Permissions:**
  - owner and staff can both add records and photos, and see the records list
  - only the owner can see or delete photos; staff see only a photo count
  - deleting a photo is a soft delete
- A record follows its entry. If the entry is voided, the record stays and is shown as বাতিল. Records are never deleted.

## Data model (server, `server/sql/001_init.sql`, additive)
- `txn_info`:
  - `txn_id uuid primary key references transactions(id)`
  - `shop_id uuid not null references shops(id)`
  - `phone text not null`
  - `name text not null`
  - `address text not null default ''`
  - `remarks text not null default ''`
  - `created_at timestamptz not null`
  - `created_by uuid references users(id)`
  - indexes `(shop_id, phone)` and `(shop_id, created_at)`
- `customer_photos`:
  - `id uuid primary key`
  - `shop_id uuid not null references shops(id)`
  - `phone text not null`
  - `kind text not null check (kind in ('nid','photo','birth','other'))`
  - `content_type text not null`
  - `size_bytes int not null`
  - `data bytea not null`
  - `created_at timestamptz not null`
  - `created_by uuid references users(id)`
  - `deleted_at timestamptz`
  - `deleted_by uuid references users(id)`
  - index `(shop_id, phone)`
- **Photos are stored in Postgres (`bytea`)** (builder's call), so the existing daily `pg_dump` backup covers them with no server changes. Expected size: about 10 new customers a day × 2 photos × 250 KB ≈ 1.8 GB a year. Moving them to files later is possible.

## Sync (additive change to sync-protocol.md)
- **New outbox table `txn_info`.** It is local in Dexie and drift. Fields sent: `txn_id`, `phone`, `name`, `address`, `remarks`, `created_at`; local only: `writer`. The payload gets `txn_info: [...]`, and the response gets `accepted.txn_info: [txn_ids]`.
- **Review (`reviewSync`):** a row is refused as `bad_info` unless all of these hold:
  - its `txn_id` is an accepted transaction in **this payload** of type `CASH_IN`, `CASH_OUT` or `FLEXI` (the same rule as legs)
  - the phone matches BR-30 after digits are normalised
  - the trimmed name is not empty

  Accepted rows are trimmed and cut as BR-36 says. Insert uses `on conflict (txn_id) do nothing`.
- **Older clients** send no `txn_info` key, which is treated as `[]`. Release order: server and web first, then the app.
- **Photos don't go through `/api/sync`** (they are binary). Each client keeps a local `photos` outbox:
  - local fields: `id`, `phone`, `kind`, `content_type`, `blob`, `created_at`
  - after each successful sync, while online, each photo is uploaded one at a time with `PUT /api/photos/{id}`
  - on 200 it is deleted locally; on 400 (`bad_photo`) it is dropped and logged; any other failure keeps it for the next sync
- **The records list = the server's records + the local `txn_info` rows still in the outbox.** Pending rows are built from the local transaction, legs and info, and marked as pending like other entries. Offline, the last fetched list is shown from a local cache.
- **Pending photos** are counted separately from the pending rows (the header's "ফোনে N" is unchanged). The records list marks such records "ছবি পাঠানো বাকি".

## API (additive; update openapi.yaml and reference.md, then run docs:check)
- **`PUT /api/photos/{id}?phone=&kind=`**
  - the body is the image bytes, with `Content-Type` `image/jpeg`, `image/png` or `image/webp`, at most 2,000,000 bytes
  - idempotent by id; returns `{ ok: true, id }`
  - `400 bad_photo` for a bad id, phone, kind, type or size
- **`GET /api/info?from=YYYY-MM-DD&to=YYYY-MM-DD&q=`** returns `{ records: [...] }`:
  - newest first, at most 300; the default range is the last 30 days (Asia/Dhaka)
  - `q` matches the name (case-insensitive substring) or phone digits (substring)
  - each record has: `txn_id`, `date`, `created_at` (ms), `txn_type`, `amount_paisa`, `pocket_id`, `status`, `phone`, `name`, `address`, `remarks`, `writer` (user name), `photo_count` (photos of that phone that aren't deleted)
- **`GET /api/customers/{phone}`** returns:
  - `{ found: false }`, or
  - `{ found: true, phone, name, address, photo_count, photos: [{ id, kind, created_at }] }`, using the latest record's name and address; `photos` is always `[]` for staff
- **`GET /api/photos/{id}`** returns the image bytes with `cache-control: private, max-age=86400`. Owner only (`403 forbidden` for staff); `404` if deleted or from another shop.
- **`DELETE /api/photos/{id}`**: owner only; a soft delete.
- Every query is scoped by `shop_id`, using postgres.js tagged templates.

## Screens

### HISAB360
- **নতুন হিসাব:**
  - Below the existing fields, a "তথ্য যোগ করুন" row expands the section.
  - The section has: phone (only for PHARMA and MOBILE), নাম*, ঠিকানা, মন্তব্য, and ছবি.
  - ছবি is a row of thumbnails, each with a kind chip and a remove ×, plus two buttons, "ছবি তুলুন" (camera) and "গ্যালারি".
  - When the phone becomes valid, the name and address fill in from the cached records or `GET /api/customers` (online), and a note says "আগের ছবি আছে: N টি".
  - The confirm sheet adds the lines নাম and ছবি N টি.
  - `/entry?info=1` opens with the section expanded.
- **রিপোর্ট:**
  - A segmented "হিসাব | তথ্য" at the top.
  - The তথ্য pane has a search field, the range chips and a list. Each row shows the name, phone, coloured amount, pocket mark, date and time, photo count, and a বাতিল or "ছবি পাঠানো বাকি" badge.
  - A floating "তথ্য +" button opens `/entry?info=1`.
  - A row opens a detail page (PageChrome) with every field and the photos:
    - owner: a grid, tap for full screen, and delete with a confirm
    - staff: "ছবি N টি · শুধু মালিক দেখতে পারেন"
    - both: "ছবি যোগ করুন"
- **New dependency:** `image_picker`, for the camera and gallery, with `maxWidth: 1600` and `imageQuality: 80`.

### Web
- **Desktop sidebar:** a new item **তথ্য +** right after নতুন হিসাব, at route `/info`. It is the entry form with the তথ্য section open. The phone-layout bottom bar is unchanged.
- **The entry form** gets the same optional section. Photos come from `<input type="file" accept="image/*" capture="environment" multiple>` and are shrunk on a canvas to JPEG. The summary page shows the name and photo count.
- **The রিপোর্ট page** gets a "হিসাব | তথ্য" tab, with the same list, a detail dialog with photos, and a "তথ্য +" button to `/info`. Each component stays under 200 lines.

## Copy (Bangla, fixed)
| Where | Text |
|---|---|
| sidebar / FAB | তথ্য + |
| entry section | তথ্য যোগ করুন |
| field labels | নাম · ঠিকানা · মন্তব্য · ছবি |
| photo buttons | ছবি তুলুন · গ্যালারি |
| kinds | এনআইডি · ছবি · জন্ম সনদ · অন্যান্য |
| errors | নাম লিখুন · ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে · ছবি ৬টির বেশি না · ছবি অনেক বড় |
| autofill note | আগের ছবি আছে: N টি |
| list | এখনো কোনো তথ্য নেই · ছবি পাঠানো বাকি · বাতিল |
| staff photo note | ছবি N টি · শুধু মালিক দেখতে পারেন |
| tabs | হিসাব · তথ্য |

## Constraints
- AGENTS.md: money in paisa; Asia/Dhaka; additive API changes; idempotent DDL; shop-scoped SQL; web components under 200 lines; CHANGELOG; an ADR; docs updated in the same commit; parity fixtures for the new review rule.
- Work on `hisab360`. Merge and deploy only with the owner's OK.
- Privacy: `public/privacy.html` must say the shop records customer details and ID photos. The Play Data safety form must declare personal info and photos (owner step).

## Left to the builder
Widget structure, local cache shape for the records list, thumbnail sizes, exact error placement. Follow existing patterns.

## Calls I made (for the owner to check)
1. Photos belong to the customer's phone, not to one entry, so repeat customers aren't photographed again.
2. Photos are stored in the database, covered by the current backup.
3. Records can't be edited or deleted; only photos can be deleted, by the owner.
4. Staff add records and photos but can't view photos.
5. Six photos at most per save, shrunk on the phone.
6. On the web, "তথ্য +" is in the desktop sidebar; on phones it is reached from রিপোর্ট → তথ্য and from নতুন হিসাব.
