# তথ্য (customer records) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let a shop save a customer's details and ID photos with a নতুন হিসাব entry, on the web and in HISAB360, and list them for the government.

**Architecture:**
- A তথ্য record is a new outbox row (`txn_info`) saved in the same local transaction as its entry and sent through `/api/sync`, refused unless its transaction is accepted in the same payload.
- Photos are binary, so they go through their own local outbox and upload with `PUT /api/photos/{id}` after each sync. They are stored in Postgres `bytea`, keyed by the customer phone.
- Read routes feed a তথ্য list under রিপোর্ট.

**Tech Stack:** TanStack Start + postgres.js (server), React + Dexie (web), Flutter + drift + riverpod + go_router + `image_picker` (HISAB360). Tests: vitest, flutter_test.

**Spec:** [docs/superpowers/specs/2026-12-25-tothy-customer-records-design.md](../specs/2026-12-25-tothy-customer-records-design.md). Read it first; the rules, API shapes and Bangla copy are fixed there and not repeated here.

## Global Constraints
- Work on branch `hisab360`. Never push or merge; `main` deploys to production.
- Money is integer paisa. Dates use Asia/Dhaka (`YYYY-MM-DD`).
- API changes are additive only. Every route change updates `docs/api/openapi.yaml` and `docs/api/reference.md`; `npm run docs:check` must pass.
- DDL in `server/sql/001_init.sql` must be idempotent (`if not exists`). Every query is scoped by `shop_id` and uses postgres.js tagged templates.
- Web feature components stay under 200 lines. `Reports.tsx` is already 211, so new UI goes in new files.
- The UI copy is exactly the spec's Copy table.
- Phone validity is BR-30 (`^01\d{9}$` after Bangla-digit conversion).
- Limits:
  - name: 80 characters
  - address: 200 characters
  - remarks: 300 characters
  - photos: 6 per save, at most 2,000,000 bytes each, of type `image/jpeg`, `image/png` or `image/webp`
  - photo kinds: `nid`, `photo`, `birth`, `other`
- Only types `CASH_IN`, `CASH_OUT` and `FLEXI` can carry a record.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Never commit `package-lock.json`.
- Checks before every commit: `npm test`, `npm run docs:check`, and `cd mobile && flutter analyze && flutter test` when `mobile/` changed. Never run two `flutter test` processes at once.

## Review Focus
1. **A rejected entry must take its তথ্য row down with it.** If the server refuses the transaction (e.g. staff `admin_only`), the info row is refused `bad_info` and purged on both clients, not retried forever. Pinned in Task 1 (policy) and Tasks 3/6 (purge).
2. **Staff must never receive photo bytes or photo ids.** `GET /api/photos/{id}` returns 403 for staff, and `GET /api/customers/{phone}` returns `photos: []` for staff. Pinned in Task 2 (pure role guard) and the live test in Task 6.
3. **A photo upload that fails offline is kept, not lost.** Only a 400 drops it. Pinned in Tasks 3 and 6.
4. **PHARMA and MOBILE entries ask for the phone inside the তথ্য section**, and the entry itself still stores no phone (BR-14 unchanged). Pinned in Tasks 4 and 7.
5. **Users who never open তথ্য see no change.** Entry validation, the summary and sync payload stay byte-identical when the section is closed. Pinned in Tasks 3 and 6 ("closed section adds no txn_info row") and the existing parity fixture still passing.

---

### Task 1: Server: schema, sync review and insert for `txn_info`, BR-36, ADR-0013

**Files:**
- Modify: `server/sql/001_init.sql`, `src/server/policy.ts`, `src/server/ledger.ts` (`applySync`)
- Modify: `docs/reference/fixtures/parity-cases.json`, `src/test/parity-fixture.test.ts` (only if it needs the new key), `src/server/policy.test.ts`
- Docs: `docs/product/business-rules.md` (BR-36), `docs/architecture/sync-protocol.md` (§2, §4, §5), `docs/architecture/data-model.md` (if present), `docs/decisions/0013-tothy-customer-records.md` and its row in the decisions README

**Interfaces:**
- Produces:
  - `export interface SyncInfo { txn_id: string; phone: string; name: string; address?: string; remarks?: string; created_at: number }`
  - `SyncBody.txn_info?: SyncInfo[]`
  - `reviewSync(...)` result gains `info: SyncInfo[]` (accepted, normalised) and rejects with `reason: "bad_info"`
  - the `/api/sync` response gains `accepted.txn_info: string[]` (txn ids)
  - `export const INFO_TYPES = new Set(["CASH_IN","CASH_OUT","FLEXI"])`

- [ ] **Step 1: Write failing tests** in `src/server/policy.test.ts`, under `describe("txn_info review")`:
  - `accepts info for an accepted CASH_IN and trims fields`: name `"  করিম  "` → `"করিম"`; address of 250 chars → 200; remarks of 400 → 300; phone `"০১৭১১১১১১১১"` → `"01711111111"`.
  - `refuses info whose transaction is refused`: an employee `REPAY_IN` txn plus info → info rejected `bad_info`.
  - `refuses info for LEND, a missing txn, a bad phone, or an empty name`: each yields `{ id: txn_id, reason: "bad_info" }`.
  - `a body without txn_info reviews exactly as before`: deep-equal to the current result for an existing fixture body, plus `info: []`.
- [ ] **Step 2: Run** `npx vitest run src/server/policy.test.ts`. Expected: FAIL (`info` undefined).
- [ ] **Step 3: Implement.**
  - The review in `policy.ts`.
  - The DDL for `txn_info` and `customer_photos` from the spec, with `create table if not exists` and `create index if not exists`.
  - In `applySync`, after transactions and legs: `insert into txn_info (...) select ... where exists (select 1 from transactions t where t.id = ${txn_id} and t.shop_id = ${actor.shop_id}) on conflict (txn_id) do nothing`. Include `txn_id` in `accepted.txn_info` when the row was inserted or already exists for this shop, the same pattern as legs (`ledger.ts:306-307`).
- [ ] **Step 4: Add fixture cases** to `parity-cases.json` under the `reviewSync` group, **generated by running the web `reviewSync`**, never typed by hand (`hisab-parity-check` skill): one accepted, one `bad_info` because its txn was refused, one with no `txn_info`.
- [ ] **Step 5: Run** `npx vitest run src/server/policy.test.ts src/test/parity-fixture.test.ts`. Expected: PASS.
- [ ] **Step 6: Write the docs:**
  - BR-36 text from the spec's Rules section
  - sync-protocol rows for the `txn_info` table, the payload and accepted keys, and the review rule
  - ADR-0013: owner decision 2026-12-25, the record is the entry, photos keyed by phone in `bytea`, and SR-01/SR-02 recommended before real NIDs
- [ ] **Step 7: Run** `npm test && npm run docs:check`. Expected: all pass.
- [ ] **Step 8: Commit** `feat(server): txn_info rows ride on /api/sync (BR-36, ADR-0013)`.

### Task 2: Server: photo, info and customer routes

**Files:**
- Create: `src/server/info.ts` (queries), `src/server/photos.ts` (validation and queries), `src/server/photos.test.ts`
- Modify: `src/server/api.ts` (routes; read the raw body for PUT), `docs/api/openapi.yaml`, `docs/api/reference.md`

**Interfaces:**
- Produces (pure, tested):
  - `export function checkPhoto(input: { id: string; phone: string; kind: string; contentType: string; size: number }): { ok: true; phone: string } | { ok: false; error: "bad_photo" }`
  - `export function canSeePhotos(role: Role): boolean` (admin only)
  - `export function infoRange(params: { from?: string; to?: string; today: string }): { from: string; to: string }` (default: the last 30 days ending today)
- Produces (DB):
  - `putPhoto(user, meta, bytes: Uint8Array)`
  - `getPhoto(user, id) → { contentType, data } | null`
  - `deletePhoto(user, id)`
  - `listInfo(user, { from, to, q }) → { records }`
  - `customerByPhone(user, phone)`
  - JSON shapes exactly as the spec's API section
- Routes:
  - `PUT /api/photos/{id}`
  - `GET /api/photos/{id}`
  - `DELETE /api/photos/{id}`
  - `GET /api/info`
  - `GET /api/customers/{phone}`

- [ ] **Step 1: Write failing tests** in `photos.test.ts`:
  - `checkPhoto accepts a jpeg of 2,000,000 bytes and normalises Bangla phone digits`
  - `checkPhoto refuses: 2,000,001 bytes, image/gif, kind "selfie", phone "123", id "x"`: each `bad_photo`
  - `canSeePhotos: admin true, employee false`
  - `infoRange: no params on 2026-12-25 gives 2026-11-26..2026-12-25; a bad date falls back to the default; from > to is swapped`
- [ ] **Step 2: Run** `npx vitest run src/server/photos.test.ts`. Expected: FAIL (module missing).
- [ ] **Step 3: Implement** the pure functions, then the DB functions and routes.
  - PUT reads `await request.arrayBuffer()` and refuses before reading when the `content-length` is over 2,000,000.
  - GET photo returns `new Response(data, { headers: { "content-type", "cache-control": "private, max-age=86400" } })`, 403 `forbidden` for staff, 404 otherwise.
  - `listInfo` joins `txn_info` → `transactions` → first leg (the pocket) → `users` (writer), with `photo_count` from `customer_photos where deleted_at is null` grouped by phone, ordered by `created_at desc` and limited to 300.
  - `q` matches with `name ilike '%' || q || '%' or phone like '%' || digits(q) || '%'` (a tagged template, with `q` passed as a parameter).
- [ ] **Step 4: Run** `npx vitest run src/server/photos.test.ts`. Expected: PASS.
- [ ] **Step 5: Smoke-test against local Docker:**
  - Run `docker compose up -d --build web`.
  - Then, with curl and an owner token: PUT a small JPEG, GET it back (same bytes), GET `/api/customers/<phone>` (photo listed), and DELETE it (GET now 404).
  - With a staff token, GET the photo → 403.

  Expected: as listed. Don't print the token.
- [ ] **Step 6: Document** all five routes in openapi.yaml and reference.md. Run `npm test && npm run docs:check`. Expected: pass, and the documented route count goes up by the new routes.
- [ ] **Step 7: Commit** `feat(server): photo, info and customer routes for তথ্য`.

### Task 3: Web: outbox, writer and photo upload

**Files:**
- Modify: `src/features/foundations/db.ts` (Dexie `version(3)`: `txn_info: 'txn_id, synced'`, `photos: 'id, phone'`; `queueEntry` extra gains `info?`; new `queuePhotos`), `src/features/foundations/sync.ts` (`buildOutbox`, `purgeAccepted`, `uploadPhotos`, `countPendingPhotos`)
- Create: `src/features/foundations/photo-resize.ts` (`shrinkImage(file: File): Promise<Blob>`, canvas, 1600 px, JPEG 0.8), `src/features/foundations/tothy.test.ts`

**Interfaces:**
- Consumes: the Task 1 payload and accepted keys; the Task 2 `PUT /api/photos/{id}`.
- Produces:
  - `queueEntry(type, pocket, amount, { phone?, party?, info?: { phone: string; name: string; address: string; remarks: string } })`: when `info` is given, writes the txn_info row in the same Dexie transaction
  - `queuePhotos(phone: string, photos: { kind: PhotoKind; blob: Blob }[]): Promise<void>`
  - `type PhotoKind = 'nid'|'photo'|'birth'|'other'`
  - `uploadPhotos(): Promise<{ sent: number; dropped: number; kept: number }>`
  - `countPendingPhotos(): Promise<number>`
  - `syncPending()` calls `uploadPhotos()` after a successful sync

- [ ] **Step 1: Write failing tests** in `tothy.test.ts` (fake-indexeddb, fetch mocked):
  - `queueEntry with info writes one txn_info row with the txn id`
  - `queueEntry without info writes no txn_info row and the outbox payload has txn_info: []`
  - `purgeAccepted removes info rows listed in accepted.txn_info and also those whose transaction was rejected`
  - `uploadPhotos: 200 deletes, 400 drops, a network error or 500 keeps`
- [ ] **Step 2: Run** `npx vitest run src/features/foundations/tothy.test.ts`. Expected: FAIL.
- [ ] **Step 3: Implement.** `shrinkImage` has no unit test (it needs a canvas); it is covered by the manual check in Task 9.
- [ ] **Step 4: Run** `npm test`. Expected: all pass, including the parity fixture.
- [ ] **Step 5: Commit** `feat(web): তথ্য outbox rows and photo upload queue`.

### Task 4: Web: the তথ্য section on the entry form, the `/info` route and the sidebar item

**Files:**
- Create: `src/features/entry/TothySection.tsx` (fields, photo picker, thumbnails, kind chips, autofill), `src/routes/info.tsx` (renders Entry with `infoOpen`), `src/features/entry/tothy-section.test.tsx`
- Modify: `src/features/entry/Entry.tsx` (an `infoOpen?: boolean` prop, validation, summary lines, passing `info` to `queueEntry` and calling `queuePhotos`), `src/features/foundations/Shell.tsx` (the desktop sidebar `items` gets `{ to: '/info', label: 'তথ্য +' }` after `/entry`; the `mobile-nav` keeps the old five; `pageTitle['/info'] = 'তথ্য +'`)

**Interfaces:**
- Consumes: Task 3 `queueEntry(..., { info })`, `queuePhotos`, `PhotoKind`; Task 2 `GET /api/customers/{phone}`.
- Produces:
  - `<TothySection pocket={string} entryPhone={string} value={TothyValue} onChange={(v) => void} />`
  - `interface TothyValue { open: boolean; phone: string; name: string; address: string; remarks: string; photos: { kind: PhotoKind; blob: Blob; url: string }[] }`
  - `export function tothyError(v: TothyValue, pocket: string): string | null`, which returns the spec's Bangla error copy

- [ ] **Step 1: Write failing tests** in `tothy-section.test.tsx`:
  - `tothyError: closed → null; open with an empty name → "নাম লিখুন"; PHARMA with a bad own phone → "ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে"; 7 photos → "ছবি ৬টির বেশি না"`
  - `the section shows its own phone field only for PHARMA and MOBILE`
  - `the sidebar lists তথ্য + right after নতুন হিসাব, and the mobile nav still has 5 items` (extend `src/test/app-routing.test.tsx` if that's where the shell is tested)
- [ ] **Step 2: Run** `npx vitest run src/features/entry src/test/app-routing.test.tsx`. Expected: FAIL.
- [ ] **Step 3: Implement.**
  - Photo input: `<input type="file" accept="image/*" capture="environment" multiple>`, then `shrinkImage`. A shrunk file over 2,000,000 bytes shows "ছবি অনেক বড়".
  - Autofill runs when the phone becomes valid and the user is online, without overwriting fields already typed.
  - Closing the section must leave the entry flow exactly as today.
- [ ] **Step 4: Run** `npm test`. Expected: pass. Check the line counts: `wc -l src/features/entry/*.tsx` shows every file under 200 lines.
- [ ] **Step 5: Commit** `feat(web): তথ্য section on নতুন হিসাব and the তথ্য + sidebar route`.

### Task 5: Web: the তথ্য tab in রিপোর্ট

**Files:**
- Create: `src/features/reports/TothyList.tsx` (search, range, rows, the "তথ্য +" link), `src/features/reports/TothyDetail.tsx` (dialog: fields, photos for the owner with delete confirm, the staff note, "ছবি যোগ করুন"), `src/features/reports/tothy-list.test.ts`
- Modify: `src/features/reports/Reports.tsx`. Add only the "হিসাব | তথ্য" switch; keep the file's line count from growing (move code out if needed).

**Interfaces:**
- Consumes: Task 2 `GET /api/info`, `GET`/`DELETE /api/photos/{id}`; Task 3 local `txn_info` rows, `queuePhotos`, `countPendingPhotos`.
- Produces: `export function mergeInfo(server: InfoRecord[], pending: InfoRecord[]): InfoRecord[]` (pending first, then server, de-duplicated by `txn_id`, newest first).

- [ ] **Step 1: Write failing tests** in `tothy-list.test.ts`:
  - `mergeInfo puts pending rows first and drops a pending row the server already has`
  - `the row label: a void record shows "বাতিল", a pending-photo record shows "ছবি পাঠানো বাকি"`
- [ ] **Step 2: Run** `npx vitest run src/features/reports`. Expected: FAIL.
- [ ] **Step 3: Implement.** The empty state is "এখনো কোনো তথ্য নেই". Staff see "ছবি N টি · শুধু মালিক দেখতে পারেন" and never request photo URLs.
- [ ] **Step 4: Run** `npm test && npm run docs:check`. Expected: pass.
- [ ] **Step 5: Commit** `feat(web): তথ্য list and detail under রিপোর্ট`.

### Task 6: HISAB360: drift tables, writer, sync and photo upload

**Files:**
- Modify:
  - `mobile/lib/core/db/database.dart`: new tables `TxnInfo` (`txnId` pk, `phone`, `name`, `address`, `remarks`, `createdAt`, `writer`) and `Photos` (`id` pk, `phone`, `kind`, `contentType`, `bytes` blob, `createdAt`); `schemaVersion` 2 with `onUpgrade: m.createTable(...)` for both; regenerate `database.g.dart` with `dart run build_runner build --delete-conflicting-outputs`
  - `mobile/lib/core/db/local_store.dart`: `queueEntry` gains `TxnInfoInput? info`; new `queuePhotos`
  - `mobile/lib/core/sync/sync_engine.dart`: payload, purge, `uploadPhotos`
  - `mobile/lib/core/api/hisab_api.dart`, `models.dart`
- Test: `mobile/test/core/local_store_test.dart`, `sync_engine_test.dart`, `hisab_api_test.dart`, and `mobile/test/live/backend_live_test.dart` (one তথ্য round-trip with a photo and a staff 403)

**Interfaces:**
- Consumes: the payload and API shapes from Tasks 1 and 2.
- Produces:
  - `class TxnInfoInput { final String phone, name, address, remarks; }`
  - `Future<void> queuePhotos(String phone, List<({String kind, Uint8List bytes, String contentType})> photos)`
  - `Future<({int sent, int dropped, int kept})> SyncEngine.uploadPhotos()`, called at the end of a successful `_sync()`
  - `HisabApi`: `putPhoto(id, phone, kind, contentType, bytes)`, `info({from, to, q}) → List<InfoRecord>`, `customer(phone) → CustomerLookup`, `photoBytes(id) → Uint8List`, `deletePhoto(id)`
  - `InfoRecord.fromJson` and `CustomerLookup.fromJson` with the spec's fields
  - a `pendingPhotos` count exposed on `HisabState`

- [ ] **Step 1: Write failing tests:**
  - local_store: `queueEntry with info writes a txn_info row in the same transaction`; `queueEntry without info writes none`
  - sync_engine:
    - `payload carries txn_info`
    - `accepted.txn_info purges them`
    - `info of a rejected txn is purged`
    - `uploadPhotos: 200 deletes, 400 drops, a SocketException or 500 keeps`
  - hisab_api: `putPhoto sends the raw bytes with content-type and the phone/kind query`; `info() parses records`
  - a drift migration test: `v1 database opens as v2 with empty txn_info and photos tables` (open a v1 schema file, or create tables at v1 then reopen)
- [ ] **Step 2: Run** `cd mobile && /c/src/flutter/bin/flutter test test/core`. Expected: FAIL.
- [ ] **Step 3: Implement.** Also run the existing parity fixture tests to make sure the old payload keys are unchanged.
- [ ] **Step 4: Run** `cd mobile && /c/src/flutter/bin/flutter analyze && /c/src/flutter/bin/flutter test`. Expected: no issues, all pass. Then, with the local backend rebuilt from Task 2, run `/c/src/flutter/bin/flutter test -t live --run-skipped test/live`. Expected: pass.
- [ ] **Step 5: Commit** `feat(mobile): তথ্য outbox, sync and photo upload`.

### Task 7: HISAB360: the তথ্য section on নতুন হিসাব

**Files:**
- Modify: `mobile/pubspec.yaml` (add `image_picker`, the latest stable version compatible with Flutter 3.47), `mobile/lib/features/entry/entry_screen.dart`, `mobile/lib/app.dart` (pass `info: s.uri.queryParameters['info'] == '1'` into `EntryScreen`)
- Create: `mobile/lib/features/entry/tothy_section.dart`, `mobile/lib/features/entry/tothy_logic.dart`, `mobile/test/widgets/tothy_section_test.dart`

**Interfaces:**
- Consumes: Task 6 `queueEntry(info:)`, `queuePhotos`, `HisabApi.customer`, the cached records.
- Produces:
  - `String? tothyError(TothyValue v, String pocket)`, the same rules and copy as the web's
  - `EntryScreen({bool info = false})`
  - the photo picker goes behind `final photoSourceProvider = Provider<PhotoSource>(...)` so tests can inject fake images, with `abstract class PhotoSource { Future<List<PickedPhoto>> camera(); Future<List<PickedPhoto>> gallery(); }`

- [ ] **Step 1: Write failing tests** in `tothy_section_test.dart`:
  - `section starts closed; তথ্য যোগ করুন opens it; /entry?info=1 starts open`
  - `own phone field only for PHARMA and MOBILE`
  - `errors: empty name → নাম লিখুন; 7 photos → ছবি ৬টির বেশি না`
  - `confirm sheet shows নাম and ছবি ২ টি when the section is filled`
  - `saving with the section filled writes txn_info and 2 photos; saving with it closed writes neither`
  - `a known phone fills name and address and shows আগের ছবি আছে: ১ টি`
  - `no overflow at 320 px with 6 thumbnails`
- [ ] **Step 2: Run** `/c/src/flutter/bin/flutter test test/widgets/tothy_section_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement** with the design system (`HxSection`, `HxGroup`, `HxSegmented`, tokens).
  - `image_picker` gets `maxWidth: 1600, imageQuality: 80`.
  - Thumbnails use `Image.memory`, and each kind chip cycles through the four kinds.
- [ ] **Step 4: Run** `/c/src/flutter/bin/flutter analyze && /c/src/flutter/bin/flutter test`. Expected: pass.
- [ ] **Step 5: Commit** `feat(mobile): তথ্য section on নতুন হিসাব with camera and gallery`.

### Task 8: HISAB360: the তথ্য pane in রিপোর্ট

**Files:**
- Create: `mobile/lib/features/reports/tothy_list.dart`, `mobile/lib/features/reports/tothy_detail.dart`, `mobile/test/widgets/tothy_list_test.dart`
- Modify: `mobile/lib/features/reports/reports_screen.dart` (the "হিসাব | তথ্য" `HxSegmented` and the FAB)

**Interfaces:**
- Consumes: Task 6 `HisabApi.info/photoBytes/deletePhoto`, `queuePhotos`, `pendingPhotos`; Task 7 `/entry?info=1`.
- Produces: `List<InfoRecord> mergeInfo(List<InfoRecord> server, List<InfoRecord> pending)`, the same rule as the web's.

- [ ] **Step 1: Write failing tests:**
  - `mergeInfo: pending first, de-duplicated by txnId`
  - `the তথ্য pane lists records with বাতিল and ছবি পাঠানো বাকি badges; an empty list shows এখনো কোনো তথ্য নেই`
  - `the FAB opens /entry?info=1 with the section open`
  - `owner detail shows photo tiles and delete asks first; staff detail shows ছবি N টি · শুধু মালিক দেখতে পারেন and makes no photo request`
  - `search narrows by name and by phone digits`
  - `no overflow at 320 px`
- [ ] **Step 2: Run** `/c/src/flutter/bin/flutter test test/widgets/tothy_list_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement.**
  - Owner photos load through `photoBytes` with the bearer token and are cached in memory for the session.
  - The offline list comes from the last fetched list, cached in settings as JSON.
- [ ] **Step 4: Run** `/c/src/flutter/bin/flutter analyze && /c/src/flutter/bin/flutter test`. Expected: pass.
- [ ] **Step 5: Commit** `feat(mobile): তথ্য list and detail under রিপোর্ট`.

### Task 9: Docs, privacy text and the check on a real phone

**Files:**
- Modify:
  - `CHANGELOG.md` `[Unreleased]` (Added: তথ্য on the web and HISAB360)
  - `docs/mobile/parity-checklist.md` (new TOTHY-01…06 rows with test names)
  - `docs/product/SRS.md` (FR rows for তথ্য)
  - `public/privacy.html` (customer details and ID photos are collected by the shop, stored on the shop's server, and visible only to the owner)
  - `docs/mobile/HISAB360.md` (the `image_picker` note)
- Owner steps: the Play Data safety form must declare personal info and photos; SR-01/SR-02 before real NIDs.

- [ ] **Step 1: Write the docs above.** Run `npm test && npm run docs:check && cd mobile && /c/src/flutter/bin/flutter analyze && /c/src/flutter/bin/flutter test`. Expected: all pass.
- [ ] **Step 2: Check on a real phone and the web:**
  - Build the profile APK, install it, and on the phone:
    - save a ৳100 bKash cash-in with তথ্য and 2 photos (camera + gallery)
    - check that হোম bKash rose by ৳100, then see the record and photos under রিপোর্ট → তথ্য
  - On the local web (`localhost:7011`), as the owner:
    - see the same record and photos
    - add one record from `/info` with a photo
  - As staff, open the record: no photos, just the note.
  - Then delete the test records from the local DB with the owner's OK.
- [ ] **Step 3: Commit** `docs: তথ্য in CHANGELOG, SRS, parity checklist and privacy draft`.

## Release order (owner steps, not part of this plan's execution)
1. The owner fills in the privacy contact and date, and OKs the merge to `main`, which deploys the server and web with the new routes.
2. Only then release the HISAB360 build that sends `txn_info`. An older server would ignore the key and the rows would wait on the phone.
