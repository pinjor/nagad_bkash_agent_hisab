# Known Issues

> Last verified against commit 255be12 on 2026-12-24.

These are behaviours found during the 2026-12-24 handover review that look wrong or wasteful but are **kept on purpose**. The owner decided to keep the web exactly as it is (ADR-0007), and HISAB360 mirrors these behaviours so both clients agree. Each entry names the fix to do once the owner reopens it. Security problems are listed separately in [known-risks.md](../security/known-risks.md).

Status for every entry unless stated otherwise: **Kept by owner decision 2026-12-24.**

## Sync and data

### KI-01 Refused entries stay on the phone forever
- **What happens:** After `/api/sync`, the client deletes only the accepted rows and the rows refused as `admin_only` (src/features/foundations/sync.ts:67). Any other refusal (`over_balance`, `bad_repayment`, `missing_person`, `bad_leg` …) stays in the outbox. It is re-sent every 15 seconds, is never shown to the user, and the header keeps showing `ফোনে ১`.
- **Impact:** The pending count never clears. The entry's amount stays in the balances on that phone (the merge adds pending rows) but never reaches the server.
- **Fix later:** Return a structured refusal and show it to the user with a "মুছে ফেলুন" action. Purge or mark those rows.

### KI-02 A refused repayment from the phone still moves money *(fixed, ADR-0017)*
- **Fixed:** the repayment and its REPAY entry are now accepted or refused together (sync-protocol §5).
- **What happens:** In `applySync` the server inserts all transactions (src/server/ledger.ts:292) before it processes loan events (src/server/ledger.ts:322). A repayment's REPAY_IN or REPAY_OUT transaction is therefore saved even when its loan event is then refused as `bad_repayment` (for example a repayment larger than what remains, or two phones repaying the same loan).
- **Impact:** The pocket balance changes but the loan's remaining amount doesn't.
- **Fix later:** Process repayment events first and skip their paired transaction when refused, or create the transaction server-side (`withTxn: true`, as `PATCH /api/loans/{id}` already does).

### KI-03 ফ্লেক্সিলোড is always ৳০ in reports
- **What happens:** The report's ফ্লেক্সিলোড figure sums `txn_type = 'FLEXI'` (src/features/reports/Reports.tsx:147), but no screen creates that type. Flexiload entries are CASH_IN or CASH_OUT on the FLEXI pocket.
- **Impact:** The figure shows ৳০ even when the flexi pocket moved. The home pocket balance is still right.
- **Fix later:** Sum by `pocket_id = 'FLEXI'`, like the other pocket figures.

### KI-04 Lists stop silently
- **What happens:** `/api/reports/days` returns at most 400 lines (src/server/ledger.ts:491). `/api/loans` returns every loan with every event, unpaged (src/server/ledger.ts:435).
- **Impact:** A long range ("সব") silently drops older lines and the totals cover only those 400. The loans response grows without limit.
- **Fix later:** Add cursor pagination, and compute totals on the server.

### KI-05 Server balance check uses the total of all pockets
- **What happens:** CASH_OUT and LEND are checked against the sum of all pockets, not the chosen pocket (src/server/ledger.ts:286; client: src/features/entry/Entry.tsx:26).
- **Impact:** ৳5,000 can be taken out of নগদ when নগদ holds ৳500, as long as the other pockets cover it. The pocket then goes negative.
- **Note:** This may be how the shop wants it (ADR-0003). Confirm with the owner before changing it.

### KI-06 Entry date uses the device's clock and time zone
- **What happens:** The web sets `date` with `new Date().toLocaleDateString('en-CA')` (src/features/foundations/db.ts:84), but the server's "today" is Asia/Dhaka.
- **Impact:** A phone set to another time zone, or with a wrong clock, files entries under the wrong day. HISAB360 uses the Dhaka date explicitly, which is the same for correctly set Bangladeshi phones.

### KI-07 Who a loan line belongs to is guessed *(mostly fixed, ADR-0017)*
- **Fixed:** money entries now carry `loan_id` / `loan_event_id`; older rows are linked once by the exact time and amount, and sync pairs older clients' rows the same way. Only rows with no unique match stay unlinked, and the owner can't change their money (`unlinked`).
- **What happens:**
  - `dayHistory` finds the person for old LEND, BORROW and REPAY lines without a `party` by matching timestamp and amount (src/server/ledger.ts:468).
  - In `applySync`, a refused LEND transaction is linked to its loan only by equal amount (src/server/ledger.ts:314).
- **Impact:** Two loans with the same amount at the same moment can be confused. A refused lend could skip the wrong loan.
- **Fix later:** Send `loan_id` on loan transactions.

### KI-08 The registration path can never run
- **What happens:** `syncPending` registers a shop when `session.pending` is set (src/features/foundations/sync.ts:58), but nothing ever sets `pending: true`. `/api/register` is still open on the server (see SR-05).
- **Impact:** Dead code that stays reachable over HTTP.

### KI-09 Schema re-applied on every start; no migrations
- **What happens:** Every server start runs all of `server/sql/001_init.sql` (src/server/db.ts:29), including the `insert into pockets … select from shops` statements.
- **Impact:** A schema change can't be versioned or rolled back.
- **Fix later:** Add numbered migrations with a `schema_migrations` table (see the `hisab-db-migration` skill).

## Screens

### KI-10 Wrong subtitle on a khata person
- **What happens:** Any detail view sets the header subtitle to `এই কর্মচারীর কাজ` ("this employee's work") (src/features/foundations/Shell.tsx:43), including a person's page in খাতা (screenshot `docs/reference/web-screens/6.jpg`).
- **HISAB360:** Shows `কার কাছে কত ধার` (the খাতা subtitle) on a person's page. This is an allowed visual fix (spec §7.4).

### KI-11 Mistakes can't be corrected; staff can't be removed *(partly fixed)*
- **What happened:** There was no UI to edit or void an entry or a loan, and no way to deactivate an employee. Only the opening balance could be undone, within 10 seconds.
- **Fixed:** staff can be edited and switched off (ADR-0014). The owner can edit or বাতিল a টাকা ঢুকেছে / বের হয়েছে / ফ্লেক্সিলোড entry from রিপোর্ট (ADR-0017, BR-38), and edit or delete people, loans and repayments in খাতা (ADR-0018, BR-39).
- **Still open:** তথ্য records and the opening balance (ADR-0019).

### KI-12 Day-card text overlaps on narrow phones
- **What happens:** In রিপোর্ট → দিন ধরে, a label and its amount collide (`ঢুকেছে৳ ২,৫০,০০১` on screenshot 1).
- **HISAB360:** The label and amount are laid out so they can't overlap (an allowed visual fix).

### KI-13 Nagad logo renders very small
- **What happens:** The Nagad mark is much smaller than the bKash and Rocket marks in the pocket circles (screenshots 9–11).
- **HISAB360:** All three marks are sized to the same visual weight (an allowed visual fix).

## Unused code

### KI-14 Code nothing uses
- `PinLock` (src/features/foundations/PinLock.tsx): never rendered. `lock` is a no-op (src/features/foundations/Provider.tsx:75), and `BACKGROUND_LOCK_MS` is unused.
- Voice (`speak`, `voice_on`, src/features/foundations/Provider.tsx:67): no screen calls it.
- Hide-balance (`hidden`, `privacy_default`): there is no toggle, and it is always off.
- `FuturePage` (src/features/foundations/FuturePage.tsx): not routed.
- Dexie stores `products`, `stock_batches`, `phone_units`, `reminders`, `day_closes`, `conflicts`: never written.
- API routes `/api/setup`, `/api/entries`, `/api/reports/day` and `PATCH /api/loans/{id}`: not called by the web.
- Env `JWT_SECRET`, `NUXT_PUBLIC_SITE_URL`, `INIT_DB`: read by nothing.
- `src/i18n/bn.ts`: not imported by any screen.

**HISAB360 does not port any of these.**
